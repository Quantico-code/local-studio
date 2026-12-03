import AppKit
import LocalStudioCore
import SwiftUI

struct EnginesView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @State private var logs: [String] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                llamaCard
                sushiCard
                if !logs.isEmpty {
                    InspectorCard("llama-server log tail") {
                        ForEach(Array(logs.enumerated()), id: \.offset) { _, line in
                            Text(line)
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(theme.textSecondary)
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Engines")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Local Studio supervises existing runtimes; it does not embed inference. Detection and process control are real. Installation stays manual in this build.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var llamaCard: some View {
        InspectorCard("llama.cpp") {
            MetricRow(label: "State", value: environment.engines.installState.summary)
            if let session = environment.engines.session {
                MetricRow(label: "Model", value: session.modelID)
                MetricRow(label: "Endpoint", value: session.baseURL.absoluteString)
                MetricRow(label: "PID", value: "\(session.processID)")
            }
            if case .found(let installation) = environment.engines.installState {
                MetricRow(label: "Binary", value: installation.binaryURL.path)
            }
            if let error = environment.engines.lastError {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .textSelection(.enabled)
            }
            Text(environment.engines.requirements.notes ?? "")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button("Detect again") {
                    Task { await environment.engines.detect() }
                }
                Button("Choose llama-server…") { chooseBinary() }
                if environment.engines.session != nil {
                    Button("Stop engine") {
                        Task {
                            await environment.engines.stop()
                            logs = []
                        }
                    }
                    .tint(theme.critical)
                }
                Spacer()
                Button("Show log tail") {
                    Task { logs = await environment.engines.logTail(maxLines: 40) }
                }
                .disabled(environment.engines.session == nil)
                Link("llama.cpp releases", destination: URL(string: "https://github.com/ggml-org/llama.cpp/releases/latest")!)
                    .font(theme.fonts.captionMedium)
            }
            Text("Suggested: brew install llama.cpp, or download a release and choose the llama-server binary. The app binds it to 127.0.0.1 on a random port and uses a per-session API key.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sushiCard: some View {
        InspectorCard("Sushi") {
            MetricRow(label: "Adapter", value: "Not implemented")
            Text("Sushi is the engine behind the verified 64 GB Qwen3.8-Flash-Next profile: STQ 2.75 bpw, 262K context, n-gram table on SSD. It requires Apple Silicon and macOS 26.2+, and its adapter is a later milestone. The catalog entry and fit math exist now; this build cannot start it.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Link("Sushi project", destination: URL(string: "https://github.com/beamivalice/sushi")!)
                .font(theme.fonts.captionMedium)
        }
    }

    private func chooseBinary() {
        let panel = NSOpenPanel()
        panel.title = "Choose llama-server"
        panel.prompt = "Choose"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        Task {
            await environment.engines.chooseBinary(at: url)
            logs = await environment.engines.logTail(maxLines: 20)
        }
    }
}
