import Foundation

struct ShopTransferOutcome {
    let success: Bool
    let cancelled: Bool
    let message: String?
}

/// Parses the progress lines `ollama pull` writes to its terminal.
enum OllamaProgress {
    private static let barCharacters = CharacterSet(charactersIn: "▕▏█▉▊▋▌▍▎▁▂▃▄▅▆▇")

    static func parse(_ rawLine: String) -> (fraction: Double?, label: String)? {
        let cleaned = rawLine.unicodeScalars.filter { !barCharacters.contains($0) }
            .map(String.init).joined()
            .replacingOccurrences(of: "\u{1B}[0-9;]*[A-Za-z]", with: "", options: .regularExpression)
            .split(whereSeparator: { $0 == " " || $0 == "\t" })
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        let lower = cleaned.lowercased()
        if lower == "success" { return (1, "Success") }
        if lower.hasPrefix("error") { return (nil, String(cleaned.prefix(110))) }
        if lower.hasPrefix("pulling manifest") { return (nil, "Reading manifest…") }
        if lower.hasPrefix("verifying sha256") { return (nil, "Verifying digest…") }
        if lower.hasPrefix("writing manifest") { return (nil, "Writing manifest…") }
        var fraction: Double?
        if let percentRange = cleaned.range(of: "[0-9]{1,3}%", options: .regularExpression) {
            let digits = cleaned[percentRange].dropLast()
            if let value = Double(digits) { fraction = min(1, max(0, value / 100)) }
        }
        var label = cleaned
        if lower.hasPrefix("pulling ") {
            label = "Pulling " + String(cleaned.dropFirst("pulling ".count))
        }
        return (fraction, String(label.prefix(96)))
    }
}

/// Downloads one variant's files in order with URLSession, reporting byte
/// progress. Files are moved into the model folder only after a 2xx response.
final class ShopTransfer: NSObject, URLSessionDownloadDelegate {
    private let root: URL
    private let repo: String
    private let files: [ShopFile]
    private let token: String?
    private let onProgress: (Int64, Int64, Double) -> Void
    private let onStatus: (String) -> Void
    private let onFinish: (ShopTransferOutcome) -> Void

    private let queue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "ai.quanti.shop.transfer"
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    private var session: URLSession?
    private var task: URLSessionDownloadTask?
    private var index = 0
    private var completedBytes: Int64 = 0
    private var totalBytes: Int64 = 0
    private var movedBytes: Int64 = 0
    private var startedAt = Date()
    private var pendingFailure: String?
    private var cancelled = false
    private var finished = false

    init(
        root: URL, repo: String, files: [ShopFile], token: String?,
        onProgress: @escaping (Int64, Int64, Double) -> Void,
        onStatus: @escaping (String) -> Void,
        onFinish: @escaping (ShopTransferOutcome) -> Void
    ) {
        self.root = root
        self.repo = repo
        self.files = files
        self.token = token
        self.onProgress = onProgress
        self.onStatus = onStatus
        self.onFinish = onFinish
        self.totalBytes = files.reduce(0) { $0 + max(0, $1.bytes) }
    }

    func start() {
        guard ShopPaths.isValidRepo(repo), !files.isEmpty,
              files.allSatisfy({ ShopPaths.isSafeRelativePath($0.path) }) else {
            finish(success: false, cancelled: false, message: "These file names are not safe to download.")
            return
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 86_400
        configuration.httpMaximumConnectionsPerHost = 1
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: queue)
        self.session = session
        startedAt = Date()
        startNext()
    }

    private func startNext() {
        guard !cancelled, !finished else { return }
        guard index < files.count else {
            finish(success: true, cancelled: false, message: nil)
            return
        }
        let file = files[index]
        guard let url = HuggingFaceCodec.resolveURL(repo: repo, path: file.path) else {
            finish(success: false, cancelled: false, message: "Cannot build a download URL for \(file.name).")
            return
        }
        let suffix = files.count > 1 ? " · \(index + 1) of \(files.count)" : ""
        emitStatus("Downloading \(file.name)\(suffix)")
        var request = URLRequest(url: url)
        request.setValue("QuantiAI/1.0 (macOS)", forHTTPHeaderField: "User-Agent")
        if let token, !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let next = session?.downloadTask(with: request)
        task = next
        next?.resume()
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(
        _ session: URLSession, downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        guard !cancelled, !finished, index < files.count else { return }
        let expected = totalBytesExpectedToWrite > 0 ? totalBytesExpectedToWrite : max(0, files[index].bytes)
        let received = completedBytes + totalBytesWritten
        if completedBytes + expected > totalBytes { totalBytes = completedBytes + expected }
        let elapsed = max(0.05, Date().timeIntervalSince(startedAt))
        emitProgress(received, max(totalBytes, received), Double(received) / elapsed)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard !cancelled, !finished else { return }
        let status = (downloadTask.response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            pendingFailure = HuggingFaceClient.explain(status: status)
            return
        }
        guard index < files.count,
              let destination = ShopPaths.fileURL(root: root, repo: repo, file: files[index].path) else {
            pendingFailure = "Cannot build a safe destination for this file."
            return
        }
        do {
            let manager = FileManager.default
            let size = try location.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size > 0, files[index].bytes <= 0 || Int64(size) == files[index].bytes else {
                pendingFailure = "Incomplete download: \(files[index].name). Retry to fetch the full file."
                return
            }
            if files[index].name.lowercased().hasSuffix(".gguf") {
                let input = try FileHandle(forReadingFrom: location)
                defer { try? input.close() }
                guard try input.read(upToCount: 4) == Data("GGUF".utf8) else {
                    pendingFailure = "Invalid GGUF header: \(files[index].name)"
                    return
                }
            }
            try manager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if manager.fileExists(atPath: destination.path) { try manager.removeItem(at: destination) }
            try manager.moveItem(at: location, to: destination)
            let attributes = try manager.attributesOfItem(atPath: destination.path)
            movedBytes = (attributes[.size] as? NSNumber)?.int64Value ?? files[index].bytes
        } catch {
            pendingFailure = "Could not save \(files[index].name): \(error.localizedDescription)"
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard !cancelled, !finished else { return }
        if let pendingFailure {
            finish(success: false, cancelled: false, message: pendingFailure)
            return
        }
        if let error {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled { return }
            finish(success: false, cancelled: false, message: "Download failed: \(error.localizedDescription)")
            return
        }
        completedBytes += max(0, movedBytes)
        movedBytes = 0
        index += 1
        startNext()
    }

    // MARK: - Control

    func cancel() {
        guard !finished else { return }
        cancelled = true
        task?.cancel()
        finish(success: false, cancelled: true, message: nil)
    }

    private func finish(success: Bool, cancelled: Bool, message: String?) {
        guard !finished else { return }
        finished = true
        session?.invalidateAndCancel()
        session = nil
        let outcome = ShopTransferOutcome(success: success, cancelled: cancelled, message: message)
        DispatchQueue.main.async { [onFinish] in onFinish(outcome) }
    }

    private func emitStatus(_ text: String) {
        DispatchQueue.main.async { [onStatus] in onStatus(text) }
    }

    private func emitProgress(_ received: Int64, _ total: Int64, _ speed: Double) {
        DispatchQueue.main.async { [onProgress] in onProgress(received, total, speed) }
    }
}

/// Runs `ollama pull <tag>` and turns its terminal output into progress.
final class OllamaPull {
    private let executable: String
    private let tag: String
    private let onProgress: (Double?, String) -> Void
    private let onFinish: (ShopTransferOutcome) -> Void
    private let process = Process()
    private let parseQueue = DispatchQueue(label: "ai.quanti.shop.ollama")
    private var buffer = ""
    private var errorTail = ""
    private var finished = false
    private var cancelled = false
    private var lastFraction: Double?
    private var lastLabel = ""

    init(
        executable: String, tag: String,
        onProgress: @escaping (Double?, String) -> Void,
        onFinish: @escaping (ShopTransferOutcome) -> Void
    ) {
        self.executable = executable
        self.tag = tag
        self.onProgress = onProgress
        self.onFinish = onFinish
    }

    func start() throws {
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = ["pull", tag]
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = HarnessStore.cliPath(existing: environment["PATH"])
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        let output = Pipe()
        let errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        output.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let self else { return }
            self.ingest(String(decoding: data, as: UTF8.self), isError: false)
        }
        errors.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let self else { return }
            self.ingest(String(decoding: data, as: UTF8.self), isError: true)
        }
        process.terminationHandler = { [weak self] process in
            DispatchQueue.main.async { self?.processEnded(process) }
        }
        try process.run()
    }

    private func ingest(_ text: String, isError: Bool) {
        parseQueue.async {
            if isError { self.errorTail = String((self.errorTail + text).suffix(2_000)) }
            self.buffer += text
            while let cut = self.buffer.firstIndex(where: { $0 == "\n" || $0 == "\r" }) {
                let line = String(self.buffer[..<cut])
                self.buffer.removeSubrange(self.buffer.startIndex...cut)
                self.handle(line)
            }
        }
    }

    private func handle(_ line: String) {
        guard let parsed = OllamaProgress.parse(line) else { return }
        if let fraction = parsed.fraction { lastFraction = fraction }
        if !parsed.label.isEmpty { lastLabel = parsed.label }
        let fraction = lastFraction
        let label = lastLabel
        DispatchQueue.main.async { [onProgress] in onProgress(fraction, label) }
    }

    private func processEnded(_ process: Process) {
        guard !finished else { return }
        finished = true
        guard !cancelled else { return }
        parseQueue.sync {
            if !buffer.isEmpty {
                let line = buffer
                buffer = ""
                handle(line)
            }
        }
        let tail = parseQueue.sync { errorTail.trimmingCharacters(in: .whitespacesAndNewlines) }
        if process.terminationStatus == 0 {
            onFinish(ShopTransferOutcome(success: true, cancelled: false, message: nil))
        } else {
            let message = tail.isEmpty
                ? "ollama pull exited with status \(process.terminationStatus)."
                : String(tail.suffix(400))
            onFinish(ShopTransferOutcome(success: false, cancelled: false, message: message))
        }
    }

    func cancel() {
        guard !finished else { return }
        finished = true
        cancelled = true
        if process.isRunning { process.terminate() }
        DispatchQueue.main.async { [onFinish] in
            onFinish(ShopTransferOutcome(success: false, cancelled: true, message: nil))
        }
    }
}
