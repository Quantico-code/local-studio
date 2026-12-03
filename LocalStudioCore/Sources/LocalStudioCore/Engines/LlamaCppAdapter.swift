import Darwin
import Foundation

/// Supervises an existing `llama-server` binary. The adapter does not download or
/// replace the runtime; the user chooses the official binary, and this code only
/// starts it with an explicit model, loopback bind, context and API key.
public actor LlamaCppAdapter: EngineAdapter {
    public nonisolated let id: EngineID = .llamaCpp
    public nonisolated let displayName = "llama.cpp"
    public nonisolated let capabilities = EngineCapabilities(
        formats: ["gguf"],
        supportsStreaming: true,
        supportsVision: true,
        supportsTools: true
    )
    public nonisolated let requirements = EngineRequirements(
        minimumMacOSMajor: nil,
        requiresAppleSilicon: false,
        notes: "Use the current official llama.cpp build. Qwen3.8 Flash Next needs a build with Qwen4 support."
    )

    private let runtimeDirectory: URL
    private let logDirectory: URL
    private var binaryOverride: URL?
    private var process: Process?
    private var logHandle: FileHandle?
    private var currentSession: EngineSession?
    private var currentLogURL: URL?

    public init(runtimeDirectory: URL, logDirectory: URL) {
        self.runtimeDirectory = runtimeDirectory
        self.logDirectory = logDirectory
    }

    public func setBinary(_ url: URL) {
        binaryOverride = url
    }

    public func detect() async -> EngineInstallState {
        if let url = binaryOverride {
            return FileManager.default.isExecutableFile(atPath: url.path)
                ? .found(EngineInstallation(binaryURL: url))
                : .unsupported("The chosen llama-server is not executable.")
        }

        for candidate in candidates() where FileManager.default.isExecutableFile(atPath: candidate.path) {
            return .found(EngineInstallation(binaryURL: candidate))
        }
        return .notFound
    }

    public func start(model: LocalModel, config: EngineConfig) async throws -> EngineSession {
        guard FileManager.default.fileExists(atPath: model.path.path) else {
            throw EngineError.modelMissing(model.path)
        }

        let installation: EngineInstallation
        switch await detect() {
        case .found(let found):
            installation = found
        case .unsupported(let reason):
            throw EngineError.unsupported(reason)
        case .notFound, .unknown, .checking:
            throw EngineError.notInstalled
        }

        await stop()

        let port: Int
        do {
            port = try PortAllocator.freeLoopbackPort()
        } catch {
            throw EngineError.portUnavailable
        }

        try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
        let logURL = logDirectory.appendingPathComponent("llama-server-\(port).log")
        FileManager.default.createFile(atPath: logURL.path, contents: nil)
        let handle = try FileHandle(forWritingTo: logURL)

        let apiKey = config.apiKey ?? UUID().uuidString
        var arguments = [
            "-m", model.path.path,
            "-ngl", String(config.gpuLayers),
            "-c", String(config.contextSize),
            "--host", "127.0.0.1",
            "--port", String(port),
            "--jinja",
            "--api-key", apiKey
        ]
        arguments.append(contentsOf: config.extraArguments)

        let child = Process()
        child.executableURL = installation.binaryURL
        child.arguments = arguments
        child.standardOutput = handle
        child.standardError = handle
        child.standardInput = FileHandle.nullDevice
        child.currentDirectoryURL = logURL.deletingLastPathComponent()
        child.environment = childEnvironment(offline: config.offline)

        do {
            try child.run()
        } catch {
            try? handle.close()
            throw EngineError.launchFailed(error.localizedDescription)
        }

        process = child
        logHandle = handle
        currentLogURL = logURL

        let baseURL = URL(string: "http://127.0.0.1:\(port)/v1")!
        let session = EngineSession(
            engineID: id,
            baseURL: baseURL,
            apiKey: apiKey,
            modelID: model.id,
            processID: child.processIdentifier,
            logURL: logURL
        )

        do {
            try await waitForHealth(port: port, process: child)
        } catch {
            let wasCancelled = error is CancellationError
            let tail = await logTail(maxLines: 12)
            await stop()
            if wasCancelled { throw CancellationError() }
            let detail = tail.isEmpty ? error.localizedDescription : "\(error.localizedDescription)\n\(tail.joined(separator: "\n"))"
            throw EngineError.healthCheckFailed(detail)
        }

        currentSession = session
        return session
    }

    public func stop() async {
        if let child = process, child.isRunning {
            child.terminate()
            for _ in 0..<20 {
                if !child.isRunning { break }
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
            if child.isRunning {
                kill(child.processIdentifier, SIGKILL)
            }
        }
        try? logHandle?.close()
        process = nil
        logHandle = nil
        currentSession = nil
        currentLogURL = nil
    }

    public func logTail(maxLines: Int) async -> [String] {
        guard let url = currentLogURL else { return [] }
        return Self.tail(of: url, maxLines: maxLines)
    }

    public func logTail(at url: URL, maxLines: Int) -> [String] {
        Self.tail(of: url, maxLines: maxLines)
    }

    private func waitForHealth(port: Int, process: Process) async throws {
        guard let healthURL = URL(string: "http://127.0.0.1:\(port)/health") else {
            throw EngineError.healthCheckFailed("Invalid health URL")
        }

        for _ in 0..<240 {
            // A stop/switch during model load must interrupt the health wait and
            // terminate the child, not hold the composer and quit for up to a minute.
            try Task.checkCancellation()
            if !process.isRunning {
                throw EngineError.healthCheckFailed("llama-server exited during startup")
            }
            var request = URLRequest(url: healthURL)
            request.timeoutInterval = 2
            if let (_, response) = try? await URLSession.shared.data(for: request),
               let http = response as? HTTPURLResponse,
               http.statusCode == 200 {
                return
            }
            try await Task.sleep(nanoseconds: 250_000_000)
        }
        throw EngineError.healthCheckFailed("Timed out after 60 seconds")
    }

    private func candidates() -> [URL] {
        var urls: [URL] = [
            runtimeDirectory.appendingPathComponent("llama-server"),
            URL(fileURLWithPath: "/opt/homebrew/bin/llama-server"),
            URL(fileURLWithPath: "/usr/local/bin/llama-server")
        ]
        if let path = ProcessInfo.processInfo.environment["PATH"] {
            for directory in path.split(separator: ":") {
                urls.append(URL(fileURLWithPath: String(directory)).appendingPathComponent("llama-server"))
            }
        }
        return urls
    }

    private func childEnvironment(offline: Bool) -> [String: String] {
        let current = ProcessInfo.processInfo.environment
        var environment: [String: String] = [
            "PATH": current["PATH"] ?? "/usr/bin:/bin:/usr/sbin:/sbin",
            "HOME": current["HOME"] ?? NSHomeDirectory(),
            "TMPDIR": current["TMPDIR"] ?? NSTemporaryDirectory()
        ]
        if offline {
            environment["HF_HUB_OFFLINE"] = "1"
            environment["TRANSFORMERS_OFFLINE"] = "1"
        }
        return environment
    }

    private static func tail(of url: URL, maxLines: Int) -> [String] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        let text = String(decoding: data, as: UTF8.self)
        let lines = text.split(whereSeparator: \.isNewline).map(String.init)
        return Array(lines.suffix(max(1, maxLines)))
    }
}
