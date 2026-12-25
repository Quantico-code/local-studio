import Foundation

/// The container runtime QCIB's sandbox needs, and the machinery to detect,
/// install and start it from inside the app so a run never begins with a
/// Docker problem the user has to solve.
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
        case .orbStack: return DockerEngine.orbStackApp
        case .dockerDesktop: return "/Applications/Docker.app"
        case .colima: return nil
        }
    }

    /// OrbStack lives in /Applications, or in the user's own Applications
    /// folder when the app installed it itself (no admin rights needed).
    static var orbStackApp: String? {
        for path in ["/Applications/OrbStack.app", NSHomeDirectory() + "/Applications/OrbStack.app"] {
            if FileManager.default.fileExists(atPath: path) { return path }
        }
        return nil
    }

    /// Extra folders the bundled docker CLI can live in, checked before PATH.
    var cliFolders: [String] {
        switch self {
        case .orbStack:
            let app = DockerEngine.orbStackApp ?? "/Applications/OrbStack.app"
            return [app + "/Contents/MacOS/xbin", app + "/Contents/MacOS/bin", NSHomeDirectory() + "/.orbstack/bin"]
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
            guard let app = DockerEngine.orbStackApp else { return nil }
            let orbctl = app + "/Contents/MacOS/bin/orbctl"
            return FileManager.default.isExecutableFile(atPath: orbctl) ? (orbctl, ["start"]) : nil
        case .dockerDesktop:
            return ("/usr/bin/open", ["-gj", "-a", "/Applications/Docker.app"])
        case .colima:
            guard let colima = QCIBStore.findExecutable("colima") else { return nil }
            return (colima, ["start"])
        }
    }

    static func detect() -> DockerEngine? {
        if orbStackApp != nil { return .orbStack }
        if FileManager.default.fileExists(atPath: "/Applications/Docker.app") { return .dockerDesktop }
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

    /// Run is always allowed: the app installs or starts whatever is missing.
    var canStartRun: Bool { true }

    var label: String {
        switch self {
        case .checking: return "Looking for a container engine…"
        case .noRuntime: return "No container engine yet — the app installs OrbStack when you run"
        case .stopped: return "Installed but stopped — the app starts it for you"
        case .starting(let step): return step
        case .ready(let version): return "Running · Docker engine \(version)"
        case .failed(let detail): return detail
        }
    }
}

extension QCIBStore {
    /// The docker command, from any engine installed on this Mac.
    static func findDocker() -> (path: String, engine: DockerEngine?)? {
        let engine = DockerEngine.detect()
        var folders = engine?.cliFolders ?? []
        folders += ["/Applications/OrbStack.app/Contents/MacOS/xbin", "/Applications/Docker.app/Contents/Resources/bin"]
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

    /// Reads the engine's state without installing or starting anything.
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

    /// Installs (when absent) and starts the engine, then reports whether it
    /// now answers. Called by the Docker card and by every run.
    func startDocker(completion: ((Bool) -> Void)? = nil) {
        guard !dockerState.isStarting else { return }
        dockerState = .starting("Preparing the container engine…")
        dockerReady = false
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let version = self.ensureDockerEngine()
            DispatchQueue.main.async {
                if let version {
                    self.dockerState = .ready(version)
                    self.dockerReady = true
                } else if case .ready = self.dockerState {
                    self.dockerReady = true
                } else if case .failed = self.dockerState {
                    self.dockerReady = false
                } else {
                    self.dockerState = .failed("The container engine did not come up.")
                    self.dockerReady = false
                }
                completion?(version != nil)
            }
        }
    }
}

extension DockerState {
    var isStarting: Bool {
        if case .starting = self { return true }
        return false
    }
}
