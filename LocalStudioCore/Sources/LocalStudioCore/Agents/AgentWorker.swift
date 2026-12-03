import Foundation

public struct AgentJobResult: Sendable, Equatable {
    public var summary: String
    public var artifacts: [AgentArtifact]
    public var handoffToRoleID: String?
    public var handoffMessage: String?

    public init(
        summary: String,
        artifacts: [AgentArtifact],
        handoffToRoleID: String? = nil,
        handoffMessage: String? = nil
    ) {
        self.summary = summary
        self.artifacts = artifacts
        self.handoffToRoleID = handoffToRoleID
        self.handoffMessage = handoffMessage
    }
}

/// Runs one job against one local OpenAI-compatible endpoint. It is a value type so
/// several jobs can run concurrently without sharing mutable prompt state. Files are
/// written into a per-team/per-job folder; nothing outside that workspace is touched.
public struct AgentWorker: Sendable {
    public let team: AgentTeam
    public let job: AgentJob
    public let role: AgentRole
    public let dependencies: [AgentJob]
    public let session: EngineSession
    public let modelName: String
    public let workspaceRoot: URL

    private let client: OpenAIClient

    public init(
        team: AgentTeam,
        job: AgentJob,
        role: AgentRole,
        dependencies: [AgentJob],
        session: EngineSession,
        modelName: String,
        workspaceRoot: URL
    ) {
        self.team = team
        self.job = job
        self.role = role
        self.dependencies = dependencies
        self.session = session
        self.modelName = modelName
        self.workspaceRoot = workspaceRoot
        self.client = OpenAIClient(baseURL: session.baseURL, apiKey: session.apiKey)
    }

    public func execute() async throws -> AgentJobResult {
        let requestID = UUID()
        let stream = client.stream(
            requestID: requestID,
            model: modelName,
            messages: [
                ChatTurn(role: "system", content: systemPrompt),
                ChatTurn(role: "user", content: userPrompt)
            ],
            options: GenerationOptions(
                temperature: role.temperature,
                topP: 0.95,
                topK: 20,
                maxTokens: 4_096,
                includeUsage: true
            )
        )

        var content = ""
        for try await delta in stream {
            try Task.checkCancellation()
            if case .content(let text) = delta {
                content.append(text)
            }
        }

        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AgentWorkerError.emptyResponse
        }

        let jobDirectory = workspaceRoot
            .appendingPathComponent(team.id, isDirectory: true)
            .appendingPathComponent(job.id.uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: jobDirectory, withIntermediateDirectories: true)

        let parsed = AgentOutputParser.parse(content)
        let summary = parsed?.summary ?? fallbackSummary(from: content)
        let notes = parsed?.notes
        var artifacts: [AgentArtifact] = []

        let canWriteArtifacts = role.tools.contains(.writeFiles)
        let canWriteReview = role.tools.contains(.review)
        if let parsed, let requested = parsed.artifacts, !requested.isEmpty {
            for (index, item) in requested.enumerated() {
                let requestedKind = AgentArtifactKind.from(item.kind)
                guard !requestedKind.isBinary else {
                    throw AgentWorkerError.toolNotPermitted(requestedKind.title)
                }
                guard canWriteArtifacts || (canWriteReview && (requestedKind == .review || requestedKind == .text)) else {
                    throw AgentWorkerError.toolNotPermitted("writeFiles")
                }
                let artifact = try write(
                    name: item.name,
                    kind: requestedKind,
                    content: item.content,
                    index: index,
                    directory: jobDirectory
                )
                artifacts.append(artifact)
            }
        } else if parsed == nil {
            artifacts.append(
                try write(
                    name: "response.md",
                    kind: .text,
                    content: content,
                    index: 0,
                    directory: jobDirectory
                )
            )
        }

        var summaryMarkdown = "# \(job.title)\n\n\(summary)\n"
        if let notes, !notes.isEmpty {
            summaryMarkdown += "\n## Notes\n\n\(notes)\n"
        }
        if let handoff = parsed?.handoff, let message = handoff.message, !message.isEmpty {
            summaryMarkdown += "\n## Handoff\n\n\(message)\n"
        }
        artifacts.append(
            try write(
                name: "summary.md",
                kind: .text,
                content: summaryMarkdown,
                index: 999,
                directory: jobDirectory
            )
        )

        var handoffRoleID: String?
        var handoffMessage: String?
        if let handoff = parsed?.handoff,
           let toRoleID = handoff.toRoleID,
           team.roles.contains(where: { $0.id == toRoleID }) {
            handoffRoleID = toRoleID
            handoffMessage = handoff.message
        }

        return AgentJobResult(
            summary: summary,
            artifacts: artifacts,
            handoffToRoleID: handoffRoleID,
            handoffMessage: handoffMessage
        )
    }

    private var systemPrompt: String {
        let roleList = team.roles
            .filter(\.enabled)
            .map { "- \($0.id): \($0.name) — \($0.title)" }
            .joined(separator: "\n")

        return """
        You are \(role.name), \(role.title), a specialist on the \(team.name) agent team.
        Team goal: \(team.goal.isEmpty ? "Not set yet." : team.goal)
        Your role mission: \(role.mission)

        You are executing exactly one job as part of a dependency graph. The app mediates
        the tools your role is permitted to use; there is no direct shell, browser or
        network access in the worker. Never claim a tool, render, build, test or play
        session ran unless it is evidenced in the supplied inputs. If your role needs an
        image, 3D, vision, browser or shell runtime that is not installed, produce a
        precise production spec and state the missing runtime.

        Permitted app-mediated tools for this role: \(role.tools.map(\.title).joined(separator: ", "))
        Unavailable adapters: \(role.tools.filter { !$0.isAvailableNow }.map(\.title).joined(separator: ", "))

        Team roles available for handoff:
        \(roleList)

        Return exactly one JSON object, with no prose outside it:
        {
          "summary": "what you delivered, in 2-4 sentences",
          "artifacts": [
            {
              "name": "relative-file-name",
              "kind": "text|code|plan|review|prompt|image|mesh|scene|file|other",
              "content": "complete file content",
              "language": "optional language identifier"
            }
          ],
          "handoff": { "toRoleID": "optional role id", "message": "optional handoff note" },
          "notes": "optional risks or next steps"
        }

        Use several small files rather than one huge file. For a code job, include the
        run command and all files needed to reproduce the result. For a review, cite
        the dependency artifact names and give blocking findings first.
        """
    }

    private var userPrompt: String {
        var sections: [String] = [
            "JOB: \(job.title)",
            "ROLE: \(role.id) — \(role.name)",
            "BRIEF:\n\(job.brief)"
        ]

        if dependencies.isEmpty {
            sections.append("DEPENDENCIES: none. This is a root job.")
        } else {
            sections.append("DEPENDENCIES (use these; do not redo their work):\n\(dependencyContext)")
        }

        if let reviewer = job.reviewerRoleID {
            sections.append("REVIEWER: \(reviewer). Make the deliverable easy to inspect.")
        }

        if role.tools.contains(.listFiles) {
            sections.append("WORKSPACE FILES (app-mediated, names only; contents need readFiles):\n\(workspaceListing)")
        }

        return sections.joined(separator: "\n\n")
    }

    private var workspaceListing: String {
        let teamRoot = workspaceRoot.appendingPathComponent(team.id, isDirectory: true)
        guard let enumerator = FileManager.default.enumerator(
            at: teamRoot,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return "No project files yet." }
        var names: [String] = []
        for case let url as URL in enumerator {
            guard names.count < 200,
                  let values = try? url.resourceValues(forKeys: [.isRegularFileKey]),
                  values.isRegularFile == true else { continue }
            let prefix = teamRoot.path + "/"
            names.append(url.path.replacingOccurrences(of: prefix, with: ""))
        }
        return names.isEmpty ? "No project files yet." : names.sorted().joined(separator: "\n")
    }

    private var dependencyContext: String {
        var lines: [String] = []
        for dependency in dependencies {
            lines.append("### \(dependency.title) [\(dependency.status.title)]")
            lines.append("Summary: \(dependency.summary ?? "No summary.")")
            for artifact in dependency.artifacts {
                lines.append("Artifact: \(artifact.name) (\(artifact.kind.title), \(artifact.path))")
                if !role.tools.contains(.readFiles) {
                    lines.append("Contents withheld: this role does not have readFiles.")
                    continue
                }
                if artifact.kind != .image, artifact.kind != .mesh, artifact.kind != .scene,
                   let prefix = readPrefix(at: artifact.path, limit: 4_000), !prefix.isEmpty {
                    lines.append("```")
                    lines.append(prefix)
                    lines.append("```")
                }
            }
        }
        return lines.joined(separator: "\n")
    }

    private func write(
        name: String,
        kind: AgentArtifactKind,
        content: String,
        index: Int,
        directory: URL
    ) throws -> AgentArtifact {
        let filename = Self.safeFilename(name, kind: kind, fallbackIndex: index)
        let url = Self.uniqueURL(directory.appendingPathComponent(filename))
        let data = Data(content.utf8)
        do {
            try data.write(to: url, options: .atomic)
        } catch {
            throw AgentWorkerError.writeFailed(error.localizedDescription)
        }
        return AgentArtifact(
            jobID: job.id,
            producerRoleID: role.id,
            name: url.lastPathComponent,
            kind: kind,
            path: url.path,
            mimeType: Self.mimeType(for: kind, filename: filename),
            bytes: UInt64(data.count),
            summary: String(content.prefix(240))
        )
    }

    private func readPrefix(at path: String, limit: Int) -> String? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }
        let data = try? handle.read(upToCount: limit)
        guard let data else { return nil }
        return String(decoding: data, as: UTF8.self)
    }

    private func fallbackSummary(from content: String) -> String {
        let singleLine = content
            .replacingOccurrences(of: "\n", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return String(singleLine.prefix(600))
    }

    private static func safeFilename(_ name: String, kind: AgentArtifactKind, fallbackIndex: Int) -> String {
        var base = URL(fileURLWithPath: name).lastPathComponent
        base = base.replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: ":", with: "-")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if base.isEmpty || base == "." || base == ".." {
            base = "artifact-\(fallbackIndex).\(kind.defaultExtension)"
        }
        if URL(fileURLWithPath: base).pathExtension.isEmpty {
            base += ".\(kind.defaultExtension)"
        }
        return base
    }

    private static func uniqueURL(_ url: URL) -> URL {
        guard FileManager.default.fileExists(atPath: url.path) else { return url }
        let directory = url.deletingLastPathComponent()
        let stem = url.deletingPathExtension().lastPathComponent
        let ext = url.pathExtension
        for index in 2...999 {
            let candidate = directory.appendingPathComponent("\(stem)-\(index).\(ext)")
            if !FileManager.default.fileExists(atPath: candidate.path) {
                return candidate
            }
        }
        return directory.appendingPathComponent("\(stem)-\(UUID().uuidString).\(ext)")
    }

    private static func mimeType(for kind: AgentArtifactKind, filename: String) -> String {
        switch kind {
        case .text, .plan, .review, .prompt: return "text/markdown"
        case .code: return "text/plain"
        case .image: return "image/png"
        case .mesh: return "model/gltf-binary"
        case .scene, .file, .other: return "application/octet-stream"
        }
    }
}

public enum AgentWorkerError: LocalizedError, Sendable, Equatable {
    case emptyResponse
    case toolNotPermitted(String)
    case writeFailed(String)

    public var errorDescription: String? {
        switch self {
        case .emptyResponse:
            return "The agent returned no content."
        case .toolNotPermitted(let tool):
            return "The role attempted to use a tool it does not have: \(tool)."
        case .writeFailed(let detail):
            return "The agent output could not be written: \(detail)"
        }
    }
}
