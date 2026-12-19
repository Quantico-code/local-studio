import SwiftUI

struct PerformanceView: View {
    @EnvironmentObject private var store: PreviewStore
    @ObservedObject private var harness = HarnessStore.shared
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
            MetricRow(label: "Startup", value: "ready · \(harness.isSample ? "sample" : "harness")")
            MetricRow(label: "Phase", value: store.phase.title)
        }
    }

    private var engineCard: some View {
        InspectorCard("Active harness") {
            MetricRow(label: "Route", value: harness.routeStatusLine)
            MetricRow(label: "Model", value: harness.isSample ? store.modelName : harness.activeModel)
            MetricRow(label: "Live generation", value: store.isStreaming ? store.phase.title : "Idle")
            MetricRow(label: "Prompt tokens", value: store.lastPromptTokens > 0 ? "\(store.lastPromptTokens)" : "—", source: .engine)
            MetricRow(label: "Completion tokens", value: store.lastCompletionTokens > 0 ? "\(store.lastCompletionTokens)" : "—", source: .engine)
            Text("Quanti AI sends each request to the harness you selected; these are the values the last request reported.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }
}
