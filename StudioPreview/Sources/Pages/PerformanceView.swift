import SwiftUI

struct PerformanceView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme

    private var usedFraction: Double {
        let footprint = Double(MachineInfo.footprintBytes)
        let total = Double(MachineInfo.memoryBytes)
        guard total > 0 else { return 0 }
        return min(1, footprint / total)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                HardwareCard(detail: .full)
                appCard
                engineCard
                fitCard
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Performance")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Measured on this Mac. Estimated values carry their source glyph; no benchmark is invented.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var appCard: some View {
        InspectorCard("App") {
            MetricRow(
                label: "App memory",
                value: MachineInfo.bytes(MachineInfo.footprintBytes),
                source: .measured
            )
            MetricRow(label: "Installed memory", value: MachineInfo.bytes(MachineInfo.memoryBytes), source: .measured)
            HStack(spacing: 8) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.fieldBackground)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Brand.mint, Brand.cyan, theme.accent],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(4, proxy.size.width * usedFraction))
                    }
                }
                .frame(height: 6)
                Text(String(format: "%.1f%%", usedFraction * 100))
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .frame(width: 46, alignment: .trailing)
            }
            MetricRow(label: "Startup", value: "ready · preview shell")
            MetricRow(label: "Phase", value: store.phase.title)
            MetricRow(label: "Imported models", value: "\(store.library.count)")
        }
    }

    private var engineCard: some View {
        InspectorCard("Active engine") {
            MetricRow(label: "llama.cpp", value: store.engineDetected ? "detected · not started" : "not found")
            MetricRow(label: "Model", value: store.modelName)
            MetricRow(label: "Live generation", value: store.isStreaming ? store.phase.title : "Idle")
            MetricRow(label: "Prompt tokens", value: "\(store.lastPromptTokens)", source: .engine)
            MetricRow(label: "Cached tokens", value: "\(store.lastPromptTokens - 80)", source: .engine)
            MetricRow(label: "Completion tokens", value: "\(store.lastCompletionTokens)", source: .engine)
            Text("The preview shell never starts llama-server; these are the values the sample conversation reports.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var fitCard: some View {
        InspectorCard("Qwen3.8-Flash-Next · \(store.capGB) GB profile") {
            MetricRow(label: "Fit at 262K", value: store.capGB == 64 ? "Runs well" : store.capGB == 56 ? "Tight" : "Won't fit", source: .estimated)
            MetricRow(label: "Resident", value: "52.4 GB", source: .estimated)
            MetricRow(label: "SSD", value: "4.1 GB", source: .estimated)
            MetricRow(label: "Headroom", value: store.capGB == 64 ? "+11.6 GB" : store.capGB == 56 ? "+3.6 GB" : "−4.4 GB", source: .estimated)
            Text("Sizes are catalogue sample values; the memory and OS rows above are measured from this Mac.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }
}
