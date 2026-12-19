import Foundation

/// Finds, starts and stops the local server binaries the Use button needs.
final class ShopServers {
    private var processes: [String: Process] = [:]

    static func findExecutable(_ name: String) -> String? {
        let manager = FileManager.default
        for folder in HarnessStore.executableFolders {
            let path = folder + "/" + name
            if manager.isExecutableFile(atPath: path) { return path }
        }
        return nil
    }

    static var isAppleSilicon: Bool {
        #if arch(arm64)
        return true
        #else
        return false
        #endif
    }

    /// Runs a short command (such as `ollama rm` or `ollama create`) off the
    /// main thread and returns its exit status and combined output.
    static func run(executable: String, arguments: [String], completion: @escaping (Int32, String) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: executable)
            process.arguments = arguments
            var environment = ProcessInfo.processInfo.environment
            environment["PATH"] = HarnessStore.cliPath(existing: environment["PATH"])
            process.environment = environment
            process.standardInput = FileHandle.nullDevice
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            do {
                try process.run()
            } catch {
                DispatchQueue.main.async { completion(-1, error.localizedDescription) }
                return
            }
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            let text = String(decoding: data, as: UTF8.self)
            DispatchQueue.main.async { completion(process.terminationStatus, text) }
        }
    }

    func isRunning(_ key: String) -> Bool {
        processes[key]?.isRunning ?? false
    }

    func stop(_ key: String) {
        if let process = processes[key], process.isRunning { process.terminate() }
        processes[key] = nil
    }

    func stopAll() {
        for key in Array(processes.keys) { stop(key) }
    }

    /// Starts a long-running server with its output appended to a log file, so
    /// a startup failure can be explained instead of guessed at.
    @discardableResult
    func launch(key: String, executable: String, arguments: [String], logURL: URL) -> Bool {
        stop(key)
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = HarnessStore.cliPath(existing: environment["PATH"])
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        let manager = FileManager.default
        try? manager.createDirectory(at: logURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !manager.fileExists(atPath: logURL.path) {
            manager.createFile(atPath: logURL.path, contents: nil)
        }
        if let handle = try? FileHandle(forWritingTo: logURL) {
            handle.seekToEndOfFile()
            process.standardOutput = handle
            process.standardError = handle
        } else {
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
        }
        do {
            try process.run()
            processes[key] = process
            return true
        } catch {
            return false
        }
    }

    func logTail(logURL: URL, bytes: Int = 300) -> String {
        guard let text = try? String(contentsOf: logURL, encoding: .utf8) else { return "" }
        return String(text.suffix(bytes)).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
