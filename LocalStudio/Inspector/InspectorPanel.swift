import LocalStudioCore
import SwiftUI

/// The Inspector reads the same chat controller and event-driven phase state as the
/// centre page. It never invents a progress step; empty values stay em dashes.
struct InspectorPanel: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme

    private var chat: ChatController { environment.chat }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                phaseCard
                usageCard
                HardwareCard(detail: .compact)
                startupCard
            }
            .padding(theme.spacing.md)
        }
        .scrollIndicators(.hidden)
        .background(theme.panelBackground)
        .task { await environment.appMemory.run() }
    }

    private var header: some View {
        HStack(spacing: theme.spacing.sm) {
            Circle()
                .fill(chat.phase.isLive ? chat.phase.tint : theme.textTertiary)
                .frame(width: 7, height: 7)
            VStack(alignment: .leading, spacing: 1) {
                Text("Inspector")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Text(chat.phase.title)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer(minLength: 4)
            Text("live")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private var phaseCard: some View {
        InspectorCard("Now") {
            MetricRow(
                label: "Engine",
                value: environment.engines.installState.summary,
                phase: .engine,
                isActive: chat.phase == .engine
            )
            MetricRow(
                label: "Load",
                value: chat.phase == .load ? "Loading…" : "—",
                phase: .load,
                isActive: chat.phase == .load
            )
            MetricRow(
                label: "Read prompt",
                value: chat.phase == .read ? "Reading…" : "—",
                phase: .read,
                isActive: chat.phase == .read
            )
            MetricRow(
                label: "First token",
                value: formattedSeconds(chat.timeToFirstToken),
                phase: .firstToken,
                isActive: chat.timeToFirstToken != nil && chat.phase != .idle
            )
            MetricRow(
                label: "Thinking",
                value: chat.phase == .think ? "Streaming reasoning" : "—",
                phase: .think,
                isActive: chat.phase == .think
            )
            MetricRow(
                label: "Writing",
                value: chat.phase == .write ? "Streaming answer" : "—",
                phase: .write,
                isActive: chat.phase == .write
            )
        }
    }

    private var usageCard: some View {
        InspectorCard("Last request") {
            MetricRow(label: "Model", value: chat.selectedModel?.displayName ?? "—")
            if let usage = chat.lastUsage {
                MetricRow(label: "Prompt tokens", value: "\(usage.promptTokens)", source: .engine)
                MetricRow(label: "Cached", value: "\(usage.cachedTokens)", source: .engine)
                MetricRow(label: "Completion", value: "\(usage.completionTokens)", source: .engine)
                if usage.reasoningTokens > 0 {
                    MetricRow(label: "Reasoning", value: "\(usage.reasoningTokens)", source: .engine)
                }
            } else {
                MetricRow(label: "Tokens", value: "—")
            }
            MetricRow(label: "TTFT", value: formattedSeconds(chat.timeToFirstToken), source: chat.timeToFirstToken == nil ? nil : .measured)
            MetricRow(label: "Generate", value: formattedSeconds(chat.generationSeconds), source: chat.generationSeconds == nil ? nil : .measured)
            if let error = chat.error {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var startupCard: some View {
        InspectorCard("App") {
            MetricRow(
                label: "App memory",
                value: HardwareFormatting.measuredBytes(environment.appMemory.footprintBytes),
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

    private func formattedSeconds(_ seconds: Double?) -> String {
        guard let seconds else { return "—" }
        if seconds < 1 {
            return String(format: "%.0f ms", seconds * 1_000)
        }
        return String(format: "%.2f s", seconds)
    }
}
