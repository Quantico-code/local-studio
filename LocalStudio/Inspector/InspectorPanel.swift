import LocalStudioCore
import SwiftUI

/// M0 Inspector: real hardware and app measurements only. The full phase timeline,
/// token stream and editable settings arrive in M5/M6, so they are absent rather than
/// faked.
struct InspectorPanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @State private var memory = AppMemorySampler()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                phaseCard
                HardwareCard(detail: .compact)
                startupCard
            }
            .padding(theme.spacing.md)
        }
        .scrollIndicators(.hidden)
        .background(theme.panelBackground)
        .task { await memory.run() }
    }

    private var header: some View {
        HStack(spacing: theme.spacing.sm) {
            Circle()
                .fill(theme.textTertiary)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 1) {
                Text("Inspector")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text("Idle")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer(minLength: 4)
            Text("M0")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var phaseCard: some View {
        InspectorCard("Now") {
            MetricRow(label: "Engine", value: "Not started", phase: .idle, isActive: false)
            MetricRow(label: "Load", value: "—", phase: .load, isActive: false)
            MetricRow(label: "Read prompt", value: "—", phase: .read, isActive: false)
            MetricRow(label: "First token", value: "—", phase: .firstToken, isActive: false)
            MetricRow(label: "Thinking", value: "—", phase: .think, isActive: false)
            MetricRow(label: "Writing", value: "—", phase: .write, isActive: false)
            Text("Phases appear here once a model is running (M1).")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var startupCard: some View {
        InspectorCard("App") {
            MetricRow(
                label: "App memory",
                value: HardwareFormatting.measuredBytes(memory.footprintBytes),
                source: .measured
            )
            MetricRow(label: "Startup", value: environment.startup.summary)
            if let warning = environment.pathWarning {
                Text(warning)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
