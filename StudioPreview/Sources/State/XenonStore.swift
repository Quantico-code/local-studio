import AppKit
import Combine
import Foundation

/// Runs the user's own checkout of the official Xenon recipe. The app never
/// bundles the closed Xenon code or weights; the installer downloads them from
/// the gated Hugging Face repositories after the user accepts the licence.
final class XenonStore: ObservableObject {
    static let shared = XenonStore()

    let tiers: [XenonTier] = [
        XenonTier(
            id: "prime",
            name: "Xenon-1 Prime",
            repo: "quantilimited/Xenon-1-Prime",
            promptModel: "Qwen/Qwen3-VL-8B-Instruct",
            imageModel: "Qwen/Qwen-Image",
            meshModel: "microsoft/TRELLIS.2-4B",
            note: "Prime warns that its models are very likely too large for a typical Mac."
        ),
        XenonTier(
            id: "apex",
            name: "Xenon-1 Apex",
            repo: "quantilimited/Xenon-1-Apex",
            promptModel: "Qwen/Qwen3-VL-30B-A3B-Instruct",
            imageModel: "Qwen/Qwen-Image-2512",
            meshModel: "microsoft/TRELLIS.2-4B",
            note: "Apex is the heaviest tier; expect it to need a workstation-class GPU."
        )
    ]

    @Published var selectedTierID = "prime"
    @Published var prompt = "A low-poly wooden crate with iron corners, three-quarter view"
    @Published var phase: XenonPhase = .idle
    @Published var logs: [String] = []
    @Published var metrics: XenonMetrics?
    @Published var image: NSImage?
    @Published var errorMessage: String?
    @Published var installedTierIDs: Set<String> = []
    @Published var installingTierID: String?
    @Published var runningTierID: String?
    @Published var isStopping = false

    private var process: Process?
    private var generation = UUID()
    private var buffer = ""

    init() {
        // Read state once at launch instead of mutating it from onAppear: on
        // macOS 12 a published change during the Models page's first layout
        // can re-enter the layout pass and keep the window from appearing.
        installedTierIDs = Self.findInstalledTiers(tiers)
    }

    private static func findInstalledTiers(_ tiers: [XenonTier]) -> Set<String> {
        var found: Set<String> = []
        for tier in tiers {
            let directory = XenonPaths.tierDirectory(tier.id)
            let script = directory.appendingPathComponent("xenon.py")
            let python = directory.appendingPathComponent(".venv/bin/python")
            if FileManager.default.fileExists(atPath: script.path),
               FileManager.default.isExecutableFile(atPath: python.path) {
                found.insert(tier.id)
            }
        }
        return found
    }

    var selectedTier: XenonTier {
        tiers.first { $0.id == selectedTierID } ?? tiers[0]
    }

    /// The official setup requires Apple Silicon or an NVIDIA/Linux host. This
    /// preview only ships for macOS, so an Intel Mac can inspect the recipe but
    /// cannot run it.
    var hardwareSupported: Bool {
        MachineInfo.isAppleSilicon && MachineInfo.memoryBytes >= 24 * 1_073_741_824
    }

    var supportNote: String {
        if !MachineInfo.isAppleSilicon {
            return "Intel Macs are not supported by the Xenon pipeline; it needs Apple Silicon or CUDA."
        }
        if MachineInfo.memoryBytes < 24 * 1_073_741_824 {
            return "Xenon asks for 24 GB or more of unified memory; this Mac reports \(MachineInfo.bytes(MachineInfo.memoryBytes))."
        }
        return "This Mac meets the pipeline's minimum hardware check. Prime and Apex may still exceed available memory."
    }

    func installState(_ tier: XenonTier) -> String {
        if installedTierIDs.contains(tier.id) { return "Ready" }
        if FileManager.default.fileExists(atPath: XenonPaths.tierDirectory(tier.id).path) {
            return "Partial"
        }
        return "Not installed"
    }

    func refreshInstallations() {
        installedTierIDs = Self.findInstalledTiers(tiers)
    }

    // MARK: - Install

    func install(_ tier: XenonTier) {
        guard process == nil, !isStopping else { return }
        guard hardwareSupported else {
            errorMessage = supportNote
            phase = .failed
            return
        }
        guard let setup = XenonPaths.setup() else {
            errorMessage = "The setup script is missing from the app bundle."
            phase = .failed
            return
        }
        let destination = XenonPaths.tierDirectory(tier.id)
        try? FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
        installingTierID = tier.id
        phase = .installing
        errorMessage = nil
        logs = [
            "setup · \(tier.name)",
            "setup · downloading the official recipe and dependencies; first run can take a long time",
            "setup · model weights download when the pipeline first runs"
        ]
        launch(
            executable: URL(fileURLWithPath: "/bin/bash"),
            arguments: [setup.path, tier.id, destination.path],
            currentDirectory: destination,
            parseResults: false
        )
    }

    func cancel() {
        guard process != nil, !isStopping else { return }
        isStopping = true
        process?.terminate()
        installingTierID = nil
        runningTierID = nil
        phase = .failed
        errorMessage = "Stopped by the user."
        appendLog("process · stopping")
    }

    // MARK: - Run

    func run() {
        guard process == nil, !isStopping else { return }
        let tier = selectedTier
        guard let bridge = XenonPaths.bridge() else {
            fail("The Xenon bridge is missing from the app bundle.")
            return
        }
        let directory = XenonPaths.tierDirectory(tier.id)
        let python = directory.appendingPathComponent(".venv/bin/python")
        guard FileManager.default.isExecutableFile(atPath: python.path),
              FileManager.default.fileExists(atPath: directory.appendingPathComponent("xenon.py").path) else {
            fail("\(tier.name) is not installed. Set it up from Models first.")
            return
        }
        let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
        let output = directory.appendingPathComponent("runs/\(stamp)", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        } catch {
            fail("Could not create the output folder: \(error.localizedDescription)")
            return
        }
        let glb = output.appendingPathComponent("xenon.glb")
        runningTierID = tier.id
        phase = .running
        metrics = nil
        image = nil
        errorMessage = nil
        buffer = ""
        logs = ["run · \(tier.name)", "run · output \(output.path)"]
        launch(
            executable: python,
            arguments: [
                bridge.path,
                "--tier", tier.id,
                "--repo-dir", directory.path,
                "--out-dir", output.path,
                "--glb", glb.path,
                "--prompt", prompt
            ],
            currentDirectory: directory,
            parseResults: true
        )
    }

    private func launch(executable: URL, arguments: [String], currentDirectory: URL, parseResults: Bool) {
        let runID = UUID()
        generation = runID
        buffer = ""
        let logDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("localstudio-xenon-\(runID.uuidString)", isDirectory: true)
        let stdoutURL = logDirectory.appendingPathComponent("stdout.log")
        let stderrURL = logDirectory.appendingPathComponent("stderr.log")
        do {
            try FileManager.default.createDirectory(at: logDirectory, withIntermediateDirectories: true)
            FileManager.default.createFile(atPath: stdoutURL.path, contents: nil)
            FileManager.default.createFile(atPath: stderrURL.path, contents: nil)
        } catch {
            fail("Could not create the process log: \(error.localizedDescription)")
            return
        }
        guard let stdout = try? FileHandle(forWritingTo: stdoutURL),
              let stderr = try? FileHandle(forWritingTo: stderrURL) else {
            try? FileManager.default.removeItem(at: logDirectory)
            fail("Could not open the process log.")
            return
        }

        let task = Process()
        task.executableURL = executable
        task.arguments = arguments
        task.currentDirectoryURL = currentDirectory
        var environment = ProcessInfo.processInfo.environment
        environment["PYTHONUNBUFFERED"] = "1"
        environment["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:" + (environment["PATH"] ?? "")
        task.environment = environment
        task.standardOutput = stdout
        task.standardError = stderr
        task.terminationHandler = { [weak self, stdout, stderr] finished in
            DispatchQueue.main.async {
                try? stdout.close()
                try? stderr.close()
                defer { try? FileManager.default.removeItem(at: logDirectory) }
                self?.finish(
                    runID: runID,
                    status: finished.terminationStatus,
                    parseResults: parseResults,
                    stdoutURL: stdoutURL,
                    stderrURL: stderrURL
                )
            }
        }
        do {
            try task.run()
            process = task
        } catch {
            try? stdout.close()
            try? stderr.close()
            try? FileManager.default.removeItem(at: logDirectory)
            process = nil
            fail("Could not start: \(error.localizedDescription)")
        }
    }

    /// The process writes to files, not pipes. A fast exit therefore cannot race
    /// a reader callback: the termination handler reads the complete stdout and
    /// stderr after the process is dead, then parses the last line.
    private func finish(runID: UUID, status: Int32, parseResults: Bool, stdoutURL: URL, stderrURL: URL) {
        guard generation == runID else { return }
        let wasStopping = isStopping
        isStopping = false
        process = nil
        if wasStopping {
            appendLog("process · stopped")
            return
        }
        if let stdout = try? String(contentsOf: stdoutURL, encoding: .utf8), !stdout.isEmpty {
            consume(stdout)
            if !buffer.isEmpty {
                consume("\n")
            }
        }
        if let stderr = try? String(contentsOf: stderrURL, encoding: .utf8) {
            for line in stderr.components(separatedBy: .newlines) {
                appendLog(line)
            }
        }
        let installedID = installingTierID
        installingTierID = nil
        runningTierID = nil
        if parseResults {
            if metrics != nil {
                phase = .succeeded
            } else if phase != .failed {
                phase = .failed
                errorMessage = "The pipeline exited (\(status)) without a result."
            }
        } else if phase == .installing {
            refreshInstallations()
            if let installedID, installedTierIDs.contains(installedID) {
                phase = .idle
                appendLog("setup · ready")
            } else {
                phase = .failed
                errorMessage = "Setup exited (\(status)); check the log."
            }
        }
    }

    private func consume(_ text: String) {
        buffer += text
        let lines = buffer.components(separatedBy: "\n")
        buffer = lines.last ?? ""
        for line in lines.dropLast() where !line.isEmpty {
            if line.hasPrefix("XENON_RESULT ") {
                decode(String(line.dropFirst("XENON_RESULT ".count)))
            } else {
                appendLog(line)
            }
        }
    }

    private func decode(_ json: String) {
        guard let data = json.data(using: .utf8) else { return }
        do {
            let payload = try JSONDecoder().decode(XenonBridgePayload.self, from: data)
            guard payload.ok else {
                fail(payload.error ?? "The pipeline reported a failure.")
                return
            }
            let result = XenonMetrics(
                prompt: payload.prompt ?? prompt,
                tokens: payload.tokens,
                tokenSeconds: payload.tokenSeconds,
                imageSeconds: payload.imageSeconds,
                meshSeconds: payload.meshSeconds,
                totalSeconds: payload.totalSeconds ?? 0,
                imagePath: payload.imagePath,
                glbPath: payload.glbPath,
                imageBytes: payload.imageBytes ?? 0,
                glbBytes: payload.glbBytes ?? 0
            )
            metrics = result
            if let path = result.imagePath {
                image = NSImage(contentsOfFile: path)
            }
            appendLog("result · \(result.totalSeconds.formatted(.number.precision(.fractionLength(1)))) s total")
        } catch {
            fail("Could not read the bridge result: \(error.localizedDescription)")
        }
    }

    private func fail(_ message: String) {
        errorMessage = message
        phase = .failed
        appendLog("error · \(message)")
    }

    private func appendLog(_ line: String) {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        logs.append(trimmed)
        if logs.count > 120 { logs.removeFirst(logs.count - 120) }
    }

    func openImage() {
        guard let path = metrics?.imagePath else { return }
        NSWorkspace.shared.open(URL(fileURLWithPath: path))
    }

    func openMesh() {
        guard let path = metrics?.glbPath else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    func openRepository(_ tier: XenonTier) {
        NSWorkspace.shared.open(tier.repoURL)
    }

    func copySetupCommand(_ tier: XenonTier) {
        let command = """
        mkdir -p "$HOME/Library/Application Support/Local Studio/Xenon/\(tier.id)" && \
        cd "$HOME/Library/Application Support/Local Studio/Xenon/\(tier.id)" && \
        python3 -m venv .bootstrap && .bootstrap/bin/pip install -q huggingface_hub && \
        .bootstrap/bin/hf download \(tier.repo) --local-dir . && \
        bash setup_mac.sh
        """
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
    }
}
