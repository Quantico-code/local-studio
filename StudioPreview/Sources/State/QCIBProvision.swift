import Foundation

/// Everything QCIB and the local engines need that is not already on this Mac:
/// the `uv` package manager, a container engine for QCIB's sandbox, the qcib
/// runner itself, and the MLX / llama.cpp / Ollama servers. Each step runs
/// inside the app, so a fresh Mac reaches a finished benchmark without the
/// user opening Terminal.
extension QCIBStore {
    static var toolsRoot: URL { ShopPaths.supportRoot.appendingPathComponent("Tools", isDirectory: true) }
    static var toolsBin: URL { toolsRoot.appendingPathComponent("bin", isDirectory: true) }
    static var mlxBin: URL { toolsRoot.appendingPathComponent("mlx/bin", isDirectory: true) }

    func report(_ text: String) {
        DispatchQueue.main.async { self.statusLine = text }
    }

    // MARK: - uv

    /// Finds uv, or downloads the official standalone binary into Tools/bin.
    func ensureUV() -> String? {
        if let uv = QCIBStore.findExecutable("uv", extra: [QCIBStore.toolsBin.path]) { return uv }
        report("Preparing the benchmark…")
        let manager = FileManager.default
        let arch = ShopServers.isAppleSilicon ? "aarch64" : "x86_64"
        let url = "https://github.com/astral-sh/uv/releases/latest/download/uv-\(arch)-apple-darwin.tar.gz"
        let archive = QCIBStore.toolsRoot.appendingPathComponent("uv.tar.gz")
        do {
            try manager.createDirectory(at: QCIBStore.toolsBin, withIntermediateDirectories: true)
            let download = QCIBStore.runSync(executable: "/usr/bin/curl",
                                             arguments: ["-fsSL", "-o", archive.path, url], timeout: 300)
            guard download.status == 0 else { return nil }
            let unpack = QCIBStore.runSync(executable: "/usr/bin/tar",
                                           arguments: ["-xzf", archive.path, "-C", QCIBStore.toolsRoot.path],
                                           timeout: 120)
            guard unpack.status == 0 else { return nil }
            let unpacked = QCIBStore.toolsRoot.appendingPathComponent("uv-\(arch)-apple-darwin/uv")
            let destination = QCIBStore.toolsBin.appendingPathComponent("uv")
            if manager.fileExists(atPath: unpacked.path) {
                if manager.fileExists(atPath: destination.path) { try? manager.removeItem(at: destination) }
                try manager.moveItem(at: unpacked, to: destination)
            }
            try? manager.removeItem(at: archive)
        } catch {
            return nil
        }
        let path = QCIBStore.toolsBin.appendingPathComponent("uv").path
        return manager.isExecutableFile(atPath: path) ? path : nil
    }

    // MARK: - Container engine

    /// The Docker engine QCIB's sandbox runs in. Uses OrbStack, Docker Desktop
    /// or Colima when present; otherwise installs OrbStack from its official
    /// download and starts it, waiting until the daemon answers.
    func ensureDockerEngine() -> String? {
        if let version = QCIBStore.dockerVersion() {
            DispatchQueue.main.async { self.dockerState = .ready(version); self.dockerReady = true }
            return version
        }
        if DockerEngine.detect() == nil {
            report("Preparing the benchmark…")
            guard installOrbStack() else {
                DispatchQueue.main.async {
                    self.dockerState = .failed("The benchmark runtime could not be set up. Check the network and press Run again.")
                    self.dockerReady = false
                }
                return nil
            }
        }
        report("Preparing the benchmark…")
        DispatchQueue.main.async { self.dockerState = .starting("Preparing the benchmark…") }
        guard let engine = DockerEngine.detect(), let command = engine.startCommand else {
            DispatchQueue.main.async {
                self.dockerState = .failed("The benchmark runtime could not be started on this Mac.")
            }
            return nil
        }
        // OrbStack starts hidden so it stays out of the Dock and never takes
        // focus; the user only sees Quanti AI.
        if engine == .orbStack, let app = DockerEngine.orbStackApp {
            let open = Process()
            open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            open.arguments = ["-gj", "-a", app]
            try? open.run()
            open.waitUntilExit()
            Thread.sleep(forTimeInterval: 1.5)
        }
        DispatchQueue.main.async { self.startedDockerEngine = true }
        let start = Process()
        start.executableURL = URL(fileURLWithPath: command.executable)
        start.arguments = command.arguments
        start.standardInput = FileHandle.nullDevice
        start.standardOutput = FileHandle.nullDevice
        start.standardError = FileHandle.nullDevice
        try? start.run()
        for second in 1...120 {
            if let version = QCIBStore.dockerVersion() {
                DispatchQueue.main.async { self.dockerState = .ready(version); self.dockerReady = true }
                return version
            }
            if second % 10 == 0 { report("Getting the benchmark ready…") }
            Thread.sleep(forTimeInterval: 1)
        }
        DispatchQueue.main.async {
            self.dockerState = .failed("The benchmark runtime did not come up in time. Its first launch may be asking for permission on screen; accept it, then press Run again.")
            self.dockerReady = false
        }
        return nil
    }

    /// Quanti AI stops the container engine it started when the app quits, so
    /// nothing keeps running in the background afterwards.
    func stopEngineIfStarted() {
        guard startedDockerEngine else { return }
        startedDockerEngine = false
        guard let engine = DockerEngine.detect(), engine == .orbStack,
              let app = DockerEngine.orbStackApp else { return }
        let orbctl = app + "/Contents/MacOS/bin/orbctl"
        guard FileManager.default.isExecutableFile(atPath: orbctl) else { return }
        let process = Process()
        process.executableURL = URL(fileURLWithPath: orbctl)
        process.arguments = ["stop"]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
    }

    /// Official OrbStack DMG, copied to ~/Applications (no admin rights needed).
    private func installOrbStack() -> Bool {
        let manager = FileManager.default
        let root = QCIBStore.toolsRoot
        let dmg = root.appendingPathComponent("OrbStack.dmg")
        let mount = root.appendingPathComponent("orbstack-mount")
        try? manager.createDirectory(at: root, withIntermediateDirectories: true)
        let download = QCIBStore.runSync(
            executable: "/usr/bin/curl",
            arguments: ["-fL", "--retry", "2", "-o", dmg.path, "https://orbstack.dev/download/stable/latest/arm64"],
            timeout: 900
        )
        guard download.status == 0 else { return false }
        _ = QCIBStore.runSync(executable: "/usr/bin/hdiutil",
                              arguments: ["attach", "-nobrowse", "-noverify", "-mountpoint", mount.path, dmg.path],
                              timeout: 120)
        let source = mount.appendingPathComponent("OrbStack.app")
        let destination = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications/OrbStack.app")
        guard manager.fileExists(atPath: source.path) else {
            _ = QCIBStore.runSync(executable: "/usr/bin/hdiutil", arguments: ["detach", mount.path, "-force"], timeout: 60)
            return false
        }
        try? manager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        if manager.fileExists(atPath: destination.path) { try? manager.removeItem(at: destination) }
        let copy = QCIBStore.runSync(executable: "/usr/bin/ditto", arguments: [source.path, destination.path], timeout: 300)
        _ = QCIBStore.runSync(executable: "/usr/bin/hdiutil", arguments: ["detach", mount.path, "-force"], timeout: 60)
        _ = QCIBStore.runSync(executable: "/usr/bin/xattr", arguments: ["-dr", "com.apple.quarantine", destination.path], timeout: 120)
        try? manager.removeItem(at: dmg)
        return copy.status == 0 && manager.fileExists(atPath: destination.path)
    }

    // MARK: - Runner and model servers

    /// QCIB itself, installed into the app's own virtualenv when missing.
    func ensureRunner() -> String? {
        applyBundledSuiteOverlay()
        if let path = qcibPath { return path }
        report("Preparing the benchmark…")
        DispatchQueue.main.async { self.install = .installing("Preparing the benchmark…") }
        return performInstall(uv: ensureUV(), python: QCIBStore.findExecutable("python3.12") ?? QCIBStore.findExecutable("python3.11"))
    }

    /// mlx_lm.server for MLX models, installed into Tools/mlx when missing.
    func ensureMLX() -> String? {
        if let server = QCIBStore.findExecutable("mlx_lm.server", extra: [QCIBStore.mlxBin.path]) { return server }
        guard ShopServers.isAppleSilicon, let uv = ensureUV() else { return nil }
        report("Preparing the model runtime…")
        let manager = FileManager.default
        try? manager.createDirectory(at: QCIBStore.toolsRoot, withIntermediateDirectories: true)
        let venv = QCIBStore.toolsRoot.appendingPathComponent("mlx")
        let make = QCIBStore.runSync(executable: uv, arguments: ["venv", venv.path, "--python", "3.12", "--clear"], timeout: 300)
        guard make.status == 0 else { return nil }
        let pip = QCIBStore.runSync(executable: uv,
                                    arguments: ["pip", "install", "--python", venv.path + "/bin/python", "mlx-lm"],
                                    timeout: 900)
        guard pip.status == 0 else { return nil }
        let server = venv.appendingPathComponent("bin/mlx_lm.server").path
        return manager.isExecutableFile(atPath: server) ? server : nil
    }

    /// llama-server for GGUF models, installed with Homebrew when missing.
    func ensureLlamaServer() -> String? {
        if let server = QCIBStore.findExecutable("llama-server") { return server }
        guard let brew = QCIBStore.findExecutable("brew", extra: ["/opt/homebrew/bin", "/usr/local/bin"]) else { return nil }
        report("Preparing the model runtime…")
        let outcome = QCIBStore.runSync(executable: brew, arguments: ["install", "llama.cpp"], timeout: 1800)
        guard outcome.status == 0 else { return nil }
        return QCIBStore.findExecutable("llama-server")
    }

    /// The Ollama server for Ollama-tagged models, installed with Homebrew.
    func ensureOllama() -> String? {
        if let ollama = QCIBStore.findExecutable("ollama") { return ollama }
        guard let brew = QCIBStore.findExecutable("brew", extra: ["/opt/homebrew/bin", "/usr/local/bin"]) else { return nil }
        report("Preparing the model runtime…")
        _ = QCIBStore.runSync(executable: brew, arguments: ["install", "ollama"], timeout: 1800)
        return QCIBStore.findExecutable("ollama")
    }
}
