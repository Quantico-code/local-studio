import Combine
import Foundation

/// Samples the few live values the shell can actually read: GPU utilization from
/// the accelerator's IOReport statistics, the sample chat stream's token rate,
/// the sample image timer and the last real Xenon run. Missing readings stay nil
/// so the UI can show an em dash instead of invented data.
final class TelemetryStore: ObservableObject {
    static let shared = TelemetryStore()

    @Published var gpuPercent: Double?
    @Published var gpuHistory: [Double] = []
    @Published var tokenHistory: [Double] = Array(repeating: 0, count: 40)
    @Published var imageHistory: [Double] = []
    @Published var contextUsed = 508
    @Published var contextLimit = 262_144
    @Published var lastImageSeconds: Double?
    @Published var lastXenon: XenonMetrics?

    private var timer: Timer?
    private var readingGPU = false

    var contextFraction: Double {
        guard contextLimit > 0 else { return 0 }
        return min(1, Double(contextUsed) / Double(contextLimit))
    }

    func start() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        tick()
    }

    private func tick() {
        let store = PreviewStore.shared
        let features = FeatureStore.shared
        contextUsed = store.lastPromptTokens + store.lastCompletionTokens
        contextLimit = HarnessStore.shared.isSample ? 262_144 : HarnessStore.shared.contextLimit

        let speed = store.isStreaming ? store.liveTokensPerSecond : 0
        append(speed, to: &tokenHistory, limit: 40)

        if let seconds = features.imageGenerationSeconds.last {
            lastImageSeconds = seconds
            imageHistory = features.imageGenerationSeconds
        }

        if XenonStore.shared.phase == .running || XenonStore.shared.phase == .installing {
            lastXenon = nil
        } else if let metrics = XenonStore.shared.metrics {
            lastXenon = metrics
        }

        readGPU()
    }

    private func append(_ value: Double, to list: inout [Double], limit: Int) {
        list.append(value)
        if list.count > limit { list.removeFirst(list.count - limit) }
    }

    private func readGPU() {
        guard !readingGPU else { return }
        readingGPU = true
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let value = Self.readGPUUtilization()
            DispatchQueue.main.async {
                guard let self else { return }
                self.gpuPercent = value
                if let value {
                    self.append(value, to: &self.gpuHistory, limit: 40)
                }
                self.readingGPU = false
            }
        }
    }

    /// `ioreg` exposes the accelerator's IOReport statistics without root. The
    /// key is present on Intel and Apple GPUs; if a future driver drops it the
    /// method returns nil and the chart stays empty.
    static func readGPUUtilization() -> Double? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/ioreg")
        process.arguments = ["-r", "-d", "1", "-c", "IOAccelerator"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
        } catch {
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard let text = String(data: data, encoding: .utf8) else { return nil }
        return gpuValue(from: text)
    }

    static func gpuValue(from text: String) -> Double? {
        guard let marker = text.range(of: "\"Device Utilization %\"=") else { return nil }
        let suffix = text[marker.upperBound...]
        let digits = suffix.prefix { $0.isNumber }
        guard !digits.isEmpty, let value = Double(digits) else { return nil }
        return min(100, max(0, value))
    }
}
