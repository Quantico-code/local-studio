import LocalStudioCore
import SwiftUI

struct PerformanceView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                HardwareCard(detail: .full)
                appCard
                engineCard
                if let model = environment.catalog.models.first, let variant = model.defaultVariant {
                    fitCard(model: model, variant: variant)
                }
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .task { await environment.appMemory.run() }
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
                value: HardwareFormatting.measuredBytes(environment.appMemory.footprintBytes),
                source: .measured
            )
            MetricRow(label: "Startup", value: environment.startup.summary)
            MetricRow(label: "Phase", value: environment.chat.phase.title)
            MetricRow(label: "Imported models", value: "\(environment.library.models.count)")
        }
    }

    private var engineCard: some View {
        InspectorCard("Active engine") {
            MetricRow(label: "llama.cpp", value: environment.engines.installState.summary)
            if let session = environment.engines.session {
                MetricRow(label: "Endpoint", value: session.baseURL.absoluteString)
                MetricRow(label: "PID", value: "\(session.processID)")
            } else {
                Text("No engine is running. Start one from Chat with an imported GGUF.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            MetricRow(label: "Live generation", value: environment.chat.isStreaming ? environment.chat.phase.title : "Idle")
            if let usage = environment.chat.lastUsage {
                MetricRow(label: "Prompt tokens", value: "\(usage.promptTokens)", source: .engine)
                MetricRow(label: "Cached tokens", value: "\(usage.cachedTokens)", source: .engine)
                MetricRow(label: "Completion tokens", value: "\(usage.completionTokens)", source: .engine)
                if usage.reasoningTokens > 0 {
                    MetricRow(label: "Reasoning tokens", value: "\(usage.reasoningTokens)", source: .engine)
                }
            }
        }
    }

    private func fitCard(model: CatalogModel, variant: ModelVariant) -> some View {
        InspectorCard("Qwen3.8-Flash-Next · 64 GB profile") {
            if let snapshot = environment.snapshot {
                let result = MemoryPlanner.plan(
                    .init(
                        variant: variant,
                        hardware: snapshot,
                        contextTokens: model.capabilities.contextMax,
                        memoryBudgetBytes: 56_000_000_000
                    )
                )
                MetricRow(label: "Fit at 262K / 56 GB cap", value: result.status.title)
                MetricRow(label: "Resident", value: result.residentDisplay, source: .estimated)
                if let ssd = result.ssdDisplay {
                    MetricRow(label: "SSD", value: ssd, source: .estimated)
                }
                MetricRow(label: "Headroom", value: result.headroomDisplay, source: .estimated)
            } else {
                Text("Scanning this Mac…")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }
}
