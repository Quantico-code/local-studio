import AppKit
import SwiftUI

struct EnginesView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var binaryPath = "/opt/homebrew/bin/llama-server"
    @State private var showingLog = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                llamaCard
                sushiCard
                if showingLog {
                    logCard
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Engines")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Local Studio supervises existing runtimes; it does not embed inference. This shell only shows the detection state — no process is started.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var llamaCard: some View {
        InspectorCard("llama.cpp") {
            MetricRow(
                label: "State",
                value: store.engineDetected ? "Found · \(binaryPath)" : "Not found",
                source: .measured
            )
            MetricRow(label: "Endpoint", value: store.engineDetected ? "127.0.0.1:—" : "—")
            MetricRow(label: "Model", value: store.modelFile)
            MetricRow(label: "Process", value: "not started (preview)")
            Text("Suggested: brew install llama.cpp, or download a release and choose the llama-server binary. The full app binds it to 127.0.0.1 on a random port and uses a per-session API key.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Button("Detect again") {
                    store.engineDetected.toggle()
                    store.log("engine · detection \(store.engineDetected ? "found llama-server" : "found nothing")")
                }
                Button("Choose llama-server…") { chooseBinary() }
                Spacer()
                Button(showingLog ? "Hide events" : "Show events") {
                    showingLog.toggle()
                }
            }
        }
    }

    private var sushiCard: some View {
        InspectorCard("Sushi") {
            MetricRow(label: "Adapter", value: "Not implemented")
            Text("Sushi is the engine behind the verified 64 GB Qwen3.8-Flash-Next profile: STQ 2.75 bpw, 262K context, n-gram table on SSD. It requires Apple Silicon and macOS 26.2+, and its adapter is a later milestone.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var logCard: some View {
        InspectorCard("Shell events") {
            Text("These are events this preview actually produced, not an engine log.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            ForEach(Array(store.eventLog.suffix(12).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func chooseBinary() {
        let panel = NSOpenPanel()
        panel.title = "Choose llama-server"
        panel.prompt = "Choose"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        binaryPath = url.path
        store.engineDetected = true
        store.log("engine · binary set to \(url.lastPathComponent)")
    }
}
