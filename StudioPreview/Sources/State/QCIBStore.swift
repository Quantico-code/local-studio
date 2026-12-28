import Foundation

/// One runnable model the QCIB page can benchmark. Only installed models whose
/// files are real runnable weights are offered; an MTP draft head is not.
struct QCIBModelChoice: Identifiable, Equatable {
    let id: String
    let name: String
    let engine: ShopEngine
    let detail: String
    let installed: InstalledModel
}

/// Drives the official QCIB command-line runner from inside the app. The app
/// never reimplements the benchmark: it launches `qcib`, reads the session
/// state QCIB writes, and renders QCIB's own report.
final class QCIBStore: ObservableObject {
    static let shared = QCIBStore()

    @Published var install: QCIBInstallState = .checking
    @Published var dockerReady = false
    @Published var dockerState: DockerState = .checking
    @Published var phase: QCIBPhase = .idle
    @Published var statusLine = "Choose an installed model, then run the QCIB pilot."
    @Published var assignments: [QCIBAssignment] = []
    @Published var report: QCIBReport?
    @Published var log: [String] = []
    @Published var sessionID: String?
    @Published var error: String?
    @Published var endpointNote = ""
    @Published var elapsed = 0.0
    @Published var runningModel = ""
    @Published var reportHTMLPath = ""
    /// True when this app started the container engine (so it may stop it again).
    var startedDockerEngine = false

    let root = ShopPaths.supportRoot.appendingPathComponent("QCIB", isDirectory: true)
    var servers = ShopServers()
    var process: Process?
    var pollTimer: Timer?
    var elapsedTimer: Timer?
    var lineBuffer = ""
    var knownSessions: Set<String> = []
    var startedAt: Date?

    static let reportScript = """
    import json, sys
    from qcib.state import SessionState
    from qcib.reporting import build_report
    print(json.dumps(build_report(SessionState.load(sys.argv[1]))))
    """

    // MARK: - Locating and installing QCIB

    var venvBin: URL { root.appendingPathComponent("venv/bin", isDirectory: true) }
    var qcibPath: String? { QCIBStore.findExecutable("qcib", extra: [venvBin.path]) }
    var pythonPath: String? { QCIBStore.findExecutable("python", extra: [venvBin.path]) }

    static func findExecutable(_ name: String, extra: [String] = []) -> String? {
        for folder in extra + HarnessStore.executableFolders {
            let path = folder + "/" + name
            if FileManager.default.isExecutableFile(atPath: path) { return path }
        }
        return nil
    }


    func refresh() {
        applyBundledSuiteOverlay()
        if let path = qcibPath {
            install = .ready(path)
        } else if case .installing = install {
            return
        } else {
            install = .missing
        }
        checkDocker()
    }

    /// The harder pilot-2 task files and scoring weights ship inside the app.
    /// They are overlaid on the installed qcib package once (before a run and
    /// right after an install), so first-use provisioning and an existing
    /// install both use the suite the app metadata describes.
    func applyBundledSuiteOverlay() {
        guard let bundled = Bundle.main.resourceURL?.appendingPathComponent("QCIB", isDirectory: true),
              let package = installedPackageDir() else { return }
        let manager = FileManager.default
        let initFile = package.appendingPathComponent("__init__.py")
        let current = (try? String(contentsOf: initFile, encoding: .utf8)) ?? ""
        guard !current.contains("pilot-2") else { return }

        for relative in ["runner.py", "scoring/weights.py"] {
            let source = bundled.appendingPathComponent(relative)
            let target = package.appendingPathComponent(relative)
            guard manager.fileExists(atPath: source.path) else { continue }
            try? manager.createDirectory(at: target.deletingLastPathComponent(), withIntermediateDirectories: true)
            if manager.fileExists(atPath: target.path) { try? manager.removeItem(at: target) }
            try? manager.copyItem(at: source, to: target)
        }
        let assignmentsSource = bundled.appendingPathComponent("benchmark/assignments", isDirectory: true)
        let assignmentsTarget = package.appendingPathComponent("benchmark/assignments", isDirectory: true)
        if manager.fileExists(atPath: assignmentsSource.path) {
            if manager.fileExists(atPath: assignmentsTarget.path) { try? manager.removeItem(at: assignmentsTarget) }
            try? manager.createDirectory(at: assignmentsTarget.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? manager.copyItem(at: assignmentsSource, to: assignmentsTarget)
        }
        // Write the marker file last, so a copy interrupted midway retries later.
        let initSource = bundled.appendingPathComponent("__init__.py")
        if manager.fileExists(atPath: initSource.path) {
            if manager.fileExists(atPath: initFile.path) { try? manager.removeItem(at: initFile) }
            try? manager.copyItem(at: initSource, to: initFile)
        }
        if let enumerator = manager.enumerator(at: package, includingPropertiesForKeys: nil) {
            for case let url as URL in enumerator where url.pathExtension == "pyc" {
                try? manager.removeItem(at: url)
            }
        }
    }

    private func installedPackageDir() -> URL? {
        let lib = root.appendingPathComponent("venv/lib", isDirectory: true)
        guard let versions = try? FileManager.default.contentsOfDirectory(at: lib, includingPropertiesForKeys: nil) else {
            return nil
        }
        for version in versions {
            let package = version.appendingPathComponent("site-packages/qcib", isDirectory: true)
            if FileManager.default.fileExists(atPath: package.path) { return package }
        }
        return nil
    }

    /// Refreshes the container engine's state (never starts it).
    func checkDocker() { refreshDocker() }

    /// One-button install: fetches uv when the Mac has none, then builds a
    /// private virtualenv with the official qcib package from the pinned tag.
    func installQCIB() {
        guard !install.isReady, !install.isInstalling else { return }
        install = .installing("Preparing the QCIB environment…")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let uv = self.ensureUV()
            let python = QCIBStore.findExecutable("python3.12") ?? QCIBStore.findExecutable("python3.11")
            guard uv != nil || python != nil else {
                self.finishInstall(.failed("The benchmark runtime could not be prepared on this Mac."))
                return
            }
            _ = self.performInstall(uv: uv, python: python)
        }
    }

    /// Builds the private virtualenv and installs the pinned qcib release.
    /// Returns the qcib command's path, or nil when a step fails.
    @discardableResult
    func performInstall(uv: String?, python: String?) -> String? {
        let manager = FileManager.default
        do {
            try manager.createDirectory(at: root, withIntermediateDirectories: true)
        } catch {
            finishInstall(.failed("Could not create \(root.path): \(error.localizedDescription)"))
            return nil
        }
        let venv = root.appendingPathComponent("venv")
        var steps: [(String, [String])] = []
        if let uv {
            steps.append((uv, ["venv", venv.path, "--python", "3.11", "--clear"]))
            steps.append((uv, ["pip", "install", "--python", venv.path + "/bin/python",
                               "git+https://github.com/Quantico-code/qcib.git@v0.1.1"]))
        } else if let python {
            steps.append((python, ["-m", "venv", "--clear", venv.path]))
            steps.append((venv.path + "/bin/python", ["-m", "pip", "install", "--upgrade", "pip"]))
            steps.append((venv.path + "/bin/python", ["-m", "pip", "install",
                          "git+https://github.com/Quantico-code/qcib.git@v0.1.1"]))
        }
        for step in steps {
            updateInstall(.installing("Preparing the benchmark…"))
            let outcome = QCIBStore.runSync(executable: step.0, arguments: step.1, timeout: 600)
            guard outcome.status == 0 else {
                let tail = outcome.output.trimmingCharacters(in: .whitespacesAndNewlines)
                finishInstall(.failed("The benchmark runtime could not be installed: \(String(tail.suffix(200)))"))
                return nil
            }
        }
        let qcib = venv.path + "/bin/qcib"
        if manager.isExecutableFile(atPath: qcib) {
            applyBundledSuiteOverlay()
            finishInstall(.ready(qcib))
            return qcib
        }
        finishInstall(.failed("The install finished but the qcib command was not created."))
        return nil
    }

    private func updateInstall(_ state: QCIBInstallState) { DispatchQueue.main.async { self.install = state } }
    private func finishInstall(_ state: QCIBInstallState) { DispatchQueue.main.async { self.install = state } }

    static func runSync(executable: String, arguments: [String], timeout: TimeInterval) -> (status: Int32, output: String) {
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
        do { try process.run() } catch { return (-1, error.localizedDescription) }
        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.1)
        }
        if process.isRunning { process.terminate() }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(decoding: data, as: UTF8.self))
    }
}
