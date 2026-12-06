import Foundation

protocol HarnessRun: AnyObject {
    func cancel()
}

/// Streams NDJSON or server-sent events from an HTTP harness. Parsing is injected
/// so the same transport serves Ollama, Strata, DeepSeek and any OpenAI server.
final class HarnessHTTPRun: NSObject, HarnessRun, URLSessionDataDelegate {
    private let request: URLRequest
    private let parser: (String) -> [HarnessEvent]
    private let onEvents: ([HarnessEvent]) -> Void
    private let onFailure: (String) -> Void
    private let onComplete: () -> Void

    private var session: URLSession?
    private var task: URLSessionDataTask?
    private var buffer = ""
    private var errorBody = ""
    private var statusCode = 0
    private var finished = false
    private var cancelled = false

    init(
        request: URLRequest,
        parser: @escaping (String) -> [HarnessEvent],
        onEvents: @escaping ([HarnessEvent]) -> Void,
        onFailure: @escaping (String) -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.request = request
        self.parser = parser
        self.onEvents = onEvents
        self.onFailure = onFailure
        self.onComplete = onComplete
    }

    func start() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 120
        configuration.timeoutIntervalForResource = 3_600
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: queue)
        self.session = session
        let task = session.dataTask(with: request)
        self.task = task
        task.resume()
    }

    func cancel() {
        cancelled = true
        task?.cancel()
        session?.invalidateAndCancel()
        finished = true
    }

    func urlSession(
        _ session: URLSession,
        dataTask: URLSessionDataTask,
        didReceive response: URLResponse,
        completionHandler: @escaping (URLSession.ResponseDisposition) -> Void
    ) {
        statusCode = (response as? HTTPURLResponse)?.statusCode ?? 0
        completionHandler(.allow)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !cancelled else { return }
        let text = String(decoding: data, as: UTF8.self)
        guard (200..<300).contains(statusCode) || statusCode == 0 else {
            if errorBody.count < 4_000 { errorBody += text }
            return
        }
        buffer += text
        drain()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard !finished else { return }
        finished = true
        guard !cancelled else { return }
        if let error {
            onFailure(error.localizedDescription)
            return
        }
        if !buffer.isEmpty {
            let line = buffer
            buffer = ""
            emit(line)
        }
        guard (200..<300).contains(statusCode) || statusCode == 0 else {
            let detail = errorBody.trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = detail.isEmpty ? "" : " · \(String(detail.prefix(600)))"
            onFailure("HTTP \(statusCode)\(suffix)")
            return
        }
        onComplete()
    }

    private func drain() {
        while let newline = buffer.firstIndex(of: "\n") {
            let line = String(buffer[..<newline])
            buffer.removeSubrange(buffer.startIndex...newline)
            emit(line)
        }
    }

    private func emit(_ line: String) {
        let events = parser(line.trimmingCharacters(in: CharacterSet(charactersIn: "\r")))
        if !events.isEmpty { onEvents(events) }
    }
}

/// Runs a CLI harness with the prompt as a real argument, never through a shell.
/// Output is decoded as it arrives; JSONL formats are split into records.
final class HarnessCLIRun: HarnessRun {
    private let executable: String
    private let arguments: [String]
    private let environment: [String: String]
    private let workingDirectory: String
    private let parseLines: Bool
    private let parser: (String) -> [HarnessEvent]
    private let onEvents: ([HarnessEvent]) -> Void
    private let onFailure: (String) -> Void
    private let onComplete: () -> Void

    private let process = Process()
    private var buffer = ""
    private var errorText = ""
    private var finished = false
    private var cancelled = false

    init(
        executable: String,
        arguments: [String],
        environment: [String: String],
        workingDirectory: String,
        parseLines: Bool,
        parser: @escaping (String) -> [HarnessEvent],
        onEvents: @escaping ([HarnessEvent]) -> Void,
        onFailure: @escaping (String) -> Void,
        onComplete: @escaping () -> Void
    ) {
        self.executable = executable
        self.arguments = arguments
        self.environment = environment
        self.workingDirectory = workingDirectory
        self.parseLines = parseLines
        self.parser = parser
        self.onEvents = onEvents
        self.onFailure = onFailure
        self.onComplete = onComplete
    }

    func start() throws {
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        process.environment = environment
        var isDirectory: ObjCBool = false
        if FileManager.default.fileExists(atPath: workingDirectory, isDirectory: &isDirectory),
           isDirectory.boolValue {
            process.currentDirectoryURL = URL(fileURLWithPath: workingDirectory)
        }

        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        // A closed stdin is what tells an agent harness there is no piped input.
        // Inheriting the app's stdin can leave a harness waiting for EOF forever.
        process.standardInput = FileHandle.nullDevice

        output.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            DispatchQueue.main.async { self?.ingest(data) }
        }
        errors.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            let text = String(decoding: data, as: UTF8.self)
            DispatchQueue.main.async {
                guard let self, self.errorText.count < 4_000 else { return }
                self.errorText += text
            }
        }
        process.terminationHandler = { [weak self] process in
            DispatchQueue.main.async { self?.finish(process) }
        }
        try process.run()
    }

    func cancel() {
        cancelled = true
        finished = true
        if process.isRunning { process.terminate() }
    }

    private func ingest(_ data: Data) {
        guard !cancelled else { return }
        let text = String(decoding: data, as: UTF8.self)
        if parseLines {
            buffer += text
            while let newline = buffer.firstIndex(of: "\n") {
                let line = String(buffer[..<newline])
                buffer.removeSubrange(buffer.startIndex...newline)
                emit(line)
            }
        } else if !text.isEmpty {
            onEvents([.text(text)])
        }
    }

    private func emit(_ line: String) {
        let events = parser(line.trimmingCharacters(in: .whitespacesAndNewlines))
        if !events.isEmpty { onEvents(events) }
    }

    private func finish(_ process: Process) {
        guard !finished else { return }
        finished = true
        guard !cancelled else { return }
        if parseLines, !buffer.isEmpty {
            emit(buffer)
            buffer = ""
        }
        if process.terminationStatus != 0 {
            let detail = errorText.trimmingCharacters(in: .whitespacesAndNewlines)
            let reason = detail.isEmpty ? "exited with status \(process.terminationStatus)" : String(detail.suffix(800))
            onFailure("\(executable) \(reason)")
            return
        }
        onComplete()
    }
}
