import SwiftUI

/// Compact live charts in the left sidebar. Every number names its source: GPU
/// is measured, the token stream is the sample reply, image time is the sample
/// timer or the last Xenon stage, and context is the sample model's window.
struct SidebarTelemetry: View {
    @EnvironmentObject private var telemetry: TelemetryStore
    @EnvironmentObject private var store: PreviewStore
    @ObservedObject private var harness = HarnessStore.shared
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                Text("TELEMETRY")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textTertiary)
                Circle()
                    .fill(theme.positive)
                    .frame(width: 5, height: 5)
                    .shadow(color: theme.positive.opacity(0.8), radius: 3)
                Spacer()
                Text("1 s")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
            }

            metricRow(
                "GPU",
                value: telemetry.gpuPercent.map { String(format: "%.0f%%", $0) } ?? "—",
                values: telemetry.gpuHistory,
                color: Brand.mint
            )
            metricRow(
                harness.isSample ? "TOKENS (SAMPLE)" : "TOKENS",
                value: String(format: "%.1f tok/s", store.liveTokensPerSecond),
                values: telemetry.tokenHistory,
                color: theme.accent
            )

            HStack(spacing: 10) {
                ContextDonut(
                    fraction: telemetry.contextFraction,
                    color: Brand.cyan,
                    lineWidth: 5
                )
                .frame(width: 46, height: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(harness.isSample ? "CONTEXT (SAMPLE)" : "CONTEXT")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(0.6)
                        .foregroundStyle(theme.textTertiary)
                    Text(telemetry.contextLimit > 0
                         ? "\(telemetry.contextUsed.formatted()) / \(telemetry.contextLimit.formatted())"
                         : "\(telemetry.contextUsed.formatted()) tokens · window unknown")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                    Text("\(store.lastPromptTokens) prompt · \(store.lastCompletionTokens) out")
                        .font(.system(size: 9))
                        .foregroundStyle(theme.textTertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            LazyVGrid(
                columns: [GridItem(.flexible()), GridItem(.flexible())],
                alignment: .leading,
                spacing: 5
            ) {
                stat("IMAGE SAMPLE", value: telemetry.lastImageSeconds.map { String(format: "%.1fs", $0) } ?? "—")
                stat("MESH LAST", value: telemetry.lastXenon?.meshSummary ?? "—")
                stat("XENON LAST", value: telemetry.lastXenon?.tokensPerSecond.map { String(format: "%.1f/s", $0) } ?? "—")
                stat("XIMG LAST", value: telemetry.lastXenon?.imageSummary ?? "—")
            }

            if !telemetry.imageHistory.isEmpty {
                Sparkline(values: telemetry.imageHistory, color: theme.warning, height: 18)
            }

            Text("GPU measured · token/context sample stream · Xenon last run")
                .font(.system(size: 8))
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(8)
        .background(
            theme.cardBackground.opacity(theme.isLit ? 0.78 : 1),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
        .accessibilityElement(children: .contain)
    }

    private func metricRow(_ label: String, value: String, values: [Double], color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text(value)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(theme.textSecondary)
            }
            Sparkline(values: values, color: color, height: 18)
        }
    }

    private func stat(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.5)
                .foregroundStyle(theme.textTertiary)
            Text(value)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(theme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
