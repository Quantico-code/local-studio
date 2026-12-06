import SwiftUI

/// The Inspector reads the same store as chat. It never invents a progress step;
/// values that are not there stay em dashes.
struct InspectorPanel: View {
    @EnvironmentObject private var store: PreviewStore
    @ObservedObject private var harness = HarnessStore.shared
    @Environment(\.studioTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                phaseCard
                usageCard
                HardwareCard(detail: .compact)
                appCard
            }
            .padding(theme.spacing.md)
        }
        .background(theme.panelBackground.opacity(theme.isLit ? 0.88 : 1))
    }

    private var header: some View {
        HStack(spacing: theme.spacing.sm) {
            Circle()
                .fill(store.phase.isLive ? theme.accent : theme.textTertiary)
                .frame(width: 7, height: 7)
                .shadow(color: store.phase.isLive ? theme.chromeGlow : .clear, radius: 5)
            VStack(alignment: .leading, spacing: 1) {
                Text("Inspector")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text(store.phase.title)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer(minLength: 4)
            Text(harness.isSample ? "sample" : (harness.activeReady ? "live" : "offline"))
                .font(theme.fonts.caption)
                .foregroundStyle(harness.activeReady ? theme.positive : theme.textTertiary)
        }
    }

    private var phaseCard: some View {
        InspectorCard("Now") {
            MetricRow(
                label: "Harness",
                value: harness.routeStatusLine,
                phase: .engine,
                isActive: store.phase == .engine
            )
            MetricRow(
                label: "Load",
                value: store.phase == .load ? "Loading…" : "—",
                phase: .load,
                isActive: store.phase == .load
            )
            MetricRow(
                label: "Read prompt",
                value: store.phase == .read ? "Reading…" : "—",
                phase: .read,
                isActive: store.phase == .read
            )
            MetricRow(
                label: "First token",
                value: store.phase == .firstToken ? "arrived" : "—",
                phase: .firstToken,
                isActive: store.phase == .firstToken
            )
            MetricRow(
                label: "Thinking",
                value: store.phase == .think ? "Streaming reasoning" : "—",
                phase: .think,
                isActive: store.phase == .think
            )
            MetricRow(
                label: "Writing",
                value: store.phase == .write ? "Streaming answer" : "—",
                phase: .write,
                isActive: store.phase == .write
            )
        }
    }

    private var usageCard: some View {
        InspectorCard("Last request") {
            MetricRow(label: "Model", value: harness.isSample ? store.modelName : harness.activeModel)
            MetricRow(label: "Prompt tokens", value: store.lastPromptTokens > 0 ? "\(store.lastPromptTokens)" : "—", source: .engine)
            MetricRow(label: "Completion", value: store.lastCompletionTokens > 0 ? "\(store.lastCompletionTokens)" : "—", source: .engine)
            MetricRow(label: "Generate", value: store.lastSeconds > 0 ? String(format: "%.2f s", store.lastSeconds) : "—", source: .measured)
            MetricRow(
                label: "Tok/s",
                value: store.lastSeconds > 0
                    ? String(format: "%.1f", Double(store.lastCompletionTokens) / max(0.1, store.lastSeconds))
                    : "—",
                source: .measured
            )
            if !harness.isSample {
                MetricRow(label: "Context", value: harness.contextSummary)
            }
        }
    }

    private var appCard: some View {
        InspectorCard("App") {
            MetricRow(
                label: "App memory",
                value: MachineInfo.bytes(MachineInfo.footprintBytes),
                source: .measured
            )
            MetricRow(label: "Startup", value: "ready · \(harness.isSample ? "sample" : "harness")")
            MetricRow(label: "Messages", value: "\(store.messages.count)")
            if store.theme.isLit {
                MetricRow(label: "Motion", value: "\(store.theme.character.chrome.rawValue) · \(String(format: "%.2f", store.theme.character.tempo))×")
            }
        }
    }
}
