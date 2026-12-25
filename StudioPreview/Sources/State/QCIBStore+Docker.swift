import Foundation

/// The container runtime QCIB's sandbox needs, and the machinery to start it
/// from inside the app so a run never begins with a Docker problem.
enum DockerEngine {
    case orbStack
    case dockerDesktop
    case colima

    var name: String {
        switch self {
        case .orbStack: return "OrbStack"
        case .dockerDesktop: return "Docker Desktop"
        case .colima: return "Colima"
        }
    }

    var appPath: String? {
        switch self {
        case .orbStack: return "/Applications/OrbStack.app"
        case .dockerDesktop: return "/Applications/Docker.app"
        case .colima: return nil
        }
    }

    /// Extra folders the bundled docker CLI can live in, checked before PATH.
    var cliFolders: [String] {
        switch self {
        case .orbStack:
            return ["/Applications/OrbStack.app/Contents/MacOS/xbin", NSHomeDirectory() + "/.orbstack/bin"]
        case .dockerDesktop:
            return ["/Applications/Docker.app/Contents/Resources/bin", NSHomeDirectory() + "/.docker/bin"]
        case .colima:
            return ["/opt/homebrew/bin", "/usr/local/bin", NSHomeDirectory() + "/.colima/bin"]
        }
    }

    /// Starts the engine the way its own product does, quietly, in the background.
    var startCommand: (executable: String, arguments: [String])? {
        switch self {
        case .orbStack:
            let orbctl = "/Applications/OrbStack.app/Contents/MacOS/bin/orbctl"
            return FileManager.default.isExecutableFile(atPath: orbctl) ? (orbctl, ["start"]) : nil
        case .dockerDesktop:
            return ("/usr/bin/open", ["-gj", "-a", "/Applications/Docker.app"])
        case .colima:
            guard let colima = QCIBStore.findExecutable("colima") else { return nil }
            return (colima, ["start"])
        }
    }

    static func detect() -> DockerEngine? {
        let manager = FileManager.default
        if manager.fileExists(atPath: "/Applications/OrbStack.app") { return .orbStack }
        if manager.fileExists(atPath: "/Applications/Docker.app") { return .dockerDesktop }
        if QCIBStore.findExecutable("colima") != nil { return .colima }
        return nil
    }
}

enum DockerState: Equatable {
    case checking
    case noRuntime
    case stopped
    case starting(String)
    case ready(String)
    case failed(String)

    var isReady: Bool {
        if case .ready = self { return true }
        return false
    }

    /// Run is allowed while the engine boots: the app finishes starting it.
    var canStartRun: Bool {
        switch self {
        case .ready, .stopped: return true
        case .starting: return true
        case .checking, .noRuntime, .failed: return false
        }
    }

    var label: String {
        switch self {
        case .checking: return "Looking for a container engine…"
        case .noRuntime: return "No container engine installed"
        case .stopped: return "Installed but not running"
        case .starting(let step): return step
        case .ready(let version): return "Running · Docker engine \(version)"
        case .failed(let detail): return detail
        }
    }
}

extension QCIBStore {
    static var orbStackCLI: String { "/Applications/OrbStack.app/Contents/MacOS/xbin" }

    /// The docker command, from any engine installed on this Mac.
    static func findDocker() -> (path: String, engine: DockerEngine?)? {
        let engine = DockerEngine.detect()
        var folders = engine?.cliFolders ?? []
        folders += [orbStackCLI, "/Applications/Docker.app/Contents/Resources/bin"]
        folders += HarnessStore.executableFolders
        let manager = FileManager.default
        for folder in folders {
            let path = folder + "/docker"
            if manager.isExecutableFile(atPath: path) { return (path, engine) }
        }
        return nil
    }

    static func dockerVersion() -> String? {
        guard let docker = findDocker() else { return nil }
        let outcome = QCIBStore.runSync(
            executable: docker.path, arguments: ["info", "--format", "{{.ServerVersion}}"], timeout: 20
        )
        let version = outcome.output.trimmingCharacters(in: .whitespacesAndNewlines)
        guard outcome.status == 0, !version.isEmpty else { return nil }
        return version
    }

    /// Reads the engine's state without starting anything.
    func refreshDocker() {
        guard case .starting = dockerState else {
            if let version = QCIBStore.dockerVersion() {
                dockerState = .ready(version)
            } else if DockerEngine.detect() == nil, QCIBStore.findDocker() == nil {
                dockerState = .noRuntime
            } else {
                dockerState = .stopped
            }
            dockerReady = dockerState.isReady
            return
        }
    }

    /// Starts the installed engine and waits for it to answer. Called by the
    /// Docker card, and automatically by Run when the engine is merely stopped.
    func startDocker(completion: ((Bool) -> Void)? = nil) {
        guard let engine = DockerEngine.detect() else {
            dockerState = .noRuntime
            dockerReady = false
            completion?(false)
            return
        }
        guard case .starting = dockerState else {
            guard let command = engine.startCommand else {
                dockerState = .failed("Could not find a way to start \(engine.name).")
                completion?(false)
                return
            }
            dockerState = .starting("Starting \(engine.name)…")
            dockerReady = false
            launchEngine(command)
            waitForEngine(engine: engine, remaining: 90, completion: completion)
            return
        }
    }

    private func launchEngine(_ command: (executable: String, arguments: [String])) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: command.executable)
        process.arguments = command.arguments
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
    }

    private func waitForEngine(engine: DockerEngine, remaining: Int, completion: ((Bool) -> Void)?) {
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            var attempts = remaining
            while attempts > 0 {
                if let version = QCIBStore.dockerVersion() {
                    DispatchQueue.main.async {
                        self.dockerState = .ready(version)
                        self.dockerReady = true
                        completion?(true)
                    }
                    return
                }
                attempts -= 1
                if attempts % 5 == 0 {
                    DispatchQueue.main.async {
                        self.dockerState = .starting("Starting \(engine.name)… \(15 - attempts / 5)s")
                    }
                }
                Thread.sleep(forTimeInterval: 1.0)
            }
            DispatchQueue.main.async {
                self.dockerState = .failed("\(engine.name) did not answer within 90 seconds. Open \(engine.name) once, finish its first-run setup, then press Retry.")
                self.dockerReady = false
                completion?(false)
            }
        }
    }
}
