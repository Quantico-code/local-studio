import Foundation

/// The file a specialist returns from one job. Generation is deliberately a JSON
/// contract: the orchestrator can validate and persist it without parsing prose.
public struct AgentOutput: Codable, Sendable, Equatable {
    public var summary: String
    public var artifacts: [AgentOutputArtifact]?
    public var handoff: AgentHandoff?
    public var notes: String?

    public init(
        summary: String,
        artifacts: [AgentOutputArtifact]? = nil,
        handoff: AgentHandoff? = nil,
        notes: String? = nil
    ) {
        self.summary = summary
        self.artifacts = artifacts
        self.handoff = handoff
        self.notes = notes
    }
}

public struct AgentOutputArtifact: Codable, Sendable, Equatable {
    public var name: String
    public var kind: String
    public var content: String
    public var language: String?

    public init(name: String, kind: String, content: String, language: String? = nil) {
        self.name = name
        self.kind = kind
        self.content = content
        self.language = language
    }
}

public struct AgentHandoff: Codable, Sendable, Equatable {
    public var toRoleID: String?
    public var message: String?

    public init(toRoleID: String? = nil, message: String? = nil) {
        self.toRoleID = toRoleID
        self.message = message
    }
}

public enum AgentOutputParser {
    /// Models often wrap JSON in a fenced block or a sentence. Take the outermost
    /// object; if it is not valid JSON, return nil and let the worker store the raw
    /// response as a text artifact rather than lose it.
    public static func parse(_ text: String) -> AgentOutput? {
        guard let candidate = jsonCandidate(from: text),
              let data = candidate.data(using: .utf8) else {
            return nil
        }
        return try? JSONDecoder().decode(AgentOutput.self, from: data)
    }

    public static func jsonCandidate(from text: String) -> String? {
        if let start = text.range(of: "```json") {
            let after = text[start.upperBound...]
            if let end = after.range(of: "```") {
                return String(after[..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if let start = text.range(of: "```") {
            let after = text[start.upperBound...]
            if let end = after.range(of: "```") {
                return String(after[..<end.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        guard let first = text.firstIndex(of: "{"),
              let last = text.lastIndex(of: "}") else {
            return nil
        }
        return String(text[first...last])
    }
}

public struct AgentPlan: Sendable, Equatable {
    public var summary: String
    public var jobs: [AgentPlanJob]

    public init(summary: String, jobs: [AgentPlanJob]) {
        self.summary = summary
        self.jobs = jobs
    }
}

public struct AgentPlanJob: Sendable, Equatable {
    public var title: String
    public var brief: String
    public var roleID: String
    public var dependsOn: [Int]
    public var priority: Int
    public var reviewerRoleID: String?

    public init(
        title: String,
        brief: String,
        roleID: String,
        dependsOn: [Int] = [],
        priority: Int = 0,
        reviewerRoleID: String? = nil
    ) {
        self.title = title
        self.brief = brief
        self.roleID = roleID
        self.dependsOn = dependsOn
        self.priority = priority
        self.reviewerRoleID = reviewerRoleID
    }
}

public enum AgentPlanValidationError: Error, Equatable, Sendable {
    case emptyPlan
    case tooManyJobs(Int)
    case unknownRole(String)
    case disabledRole(String)
    case emptyTitle(Int)
    case emptyBrief(Int)
    case dependencyOutOfRange(Int, Int)
    case selfDependency(Int)
    case cycle
    case unknownReviewer(String)
}

public enum AgentPlanValidator {
    public static func validate(_ plan: AgentPlan, roles: [AgentRole], maximumJobs: Int = 24) throws {
        guard !plan.jobs.isEmpty else { throw AgentPlanValidationError.emptyPlan }
        guard plan.jobs.count <= maximumJobs else {
            throw AgentPlanValidationError.tooManyJobs(plan.jobs.count)
        }
        let roleIDs = Set(roles.map(\.id))
        let enabledIDs = Set(roles.filter(\.enabled).map(\.id))
        for (index, job) in plan.jobs.enumerated() {
            guard roleIDs.contains(job.roleID) else {
                throw AgentPlanValidationError.unknownRole(job.roleID)
            }
            guard enabledIDs.contains(job.roleID) else {
                throw AgentPlanValidationError.disabledRole(job.roleID)
            }
            guard !job.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AgentPlanValidationError.emptyTitle(index)
            }
            guard !job.brief.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw AgentPlanValidationError.emptyBrief(index)
            }
            if let reviewer = job.reviewerRoleID, !roleIDs.contains(reviewer) {
                throw AgentPlanValidationError.unknownReviewer(reviewer)
            }
            for dependency in job.dependsOn {
                guard dependency >= 0, dependency < plan.jobs.count else {
                    throw AgentPlanValidationError.dependencyOutOfRange(index, dependency)
                }
                guard dependency != index else {
                    throw AgentPlanValidationError.selfDependency(index)
                }
            }
        }

        // Depth-first cycle check.
        var visiting = Set<Int>()
        var visited = Set<Int>()
        func visit(_ index: Int) throws {
            if visited.contains(index) { return }
            if visiting.contains(index) { throw AgentPlanValidationError.cycle }
            visiting.insert(index)
            for dependency in plan.jobs[index].dependsOn {
                try visit(dependency)
            }
            visiting.remove(index)
            visited.insert(index)
        }
        for index in plan.jobs.indices {
            try visit(index)
        }
    }
}
