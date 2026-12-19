import SwiftUI

/// Auto context: reserve only what the conversation needs and let the window grow
/// as the chat grows. Ollama takes `num_ctx` with every request, so Quanti AI can
/// size its KV cache; every other server allocates its window at launch.
struct ContextCard: View {
    @ObservedObject private var harness = HarnessStore.shared
    @Environment(\.studioTheme) private var theme

    var body: some View {
        InspectorCard("Context window") {
            if harness.isSample {
                Text("The offline sample has no model, so there is no window to size. Pick a harness to see it.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let preset = harness.activePreset {
                header(preset)
                if HarnessStore.ownsContext(preset) {
                    ceilingRow(preset)
                }
                MetricRow(
                    label: "Last prompt",
                    value: harness.contextEstimate > 0
                        ? "\(ContextBudget.label(harness.contextEstimate)) estimated"
                        : "—",
                    source: .estimated
                )
                if HarnessStore.ownsContext(preset) {
                    MetricRow(
                        label: "Reserved",
                        value: ContextBudget.label(harness.contextLimit)
                            + (harness.contextMode == .auto ? " auto" : " fixed")
                    )
                } else {
                    MetricRow(label: "Window", value: "server-sized", source: nil)
                }
                if let resident = harness.residentContext {
                    MetricRow(label: "Loaded", value: ContextBudget.label(resident), source: .engine)
                }
                if let master = harness.catalogMasterContext {
                    MetricRow(label: "Model card", value: ContextBudget.label(master))
                }
                if harness.ceilingCappedByModel {
                    Text("The model card caps this window; a larger KV cache would only spend memory.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if harness.contextOverflows {
                    Text("This chat is at the ceiling, so the server may drop the oldest turns. Raise the ceiling or start a new chat.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(explanation(preset))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func header(_ preset: HarnessPreset) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(harness.contextSummary)
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textPrimary)
            Spacer(minLength: 8)
            if HarnessStore.ownsContext(preset) {
                modeButton(.auto)
                modeButton(.fixed)
            }
        }
    }

    private func ceilingRow(_ preset: HarnessPreset) -> some View {
        HStack(spacing: 6) {
            Text(harness.contextMode == .auto ? "Ceiling" : "Window")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            stepButton("minus.circle", delta: -1)
            // The number shown is the one in force, so a capped window never
            // reads as a larger reservation than the request will ask for.
            Text(ContextBudget.label(harness.effectiveCeiling(for: preset)))
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textPrimary)
                .frame(minWidth: 44)
            stepButton("plus.circle", delta: 1)
            Spacer()
            Text(harness.ceilingCappedByModel
                 ? "capped by the model card"
                 : (harness.contextMode == .auto ? "auto stops here" : "always this size"))
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }

    private func modeButton(_ mode: ContextMode) -> some View {
        let selected = harness.contextMode == mode
        return Button {
            harness.contextMode = mode
        } label: {
            Text(mode.label)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(selected ? theme.accent : theme.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(
                    selected ? theme.accent.opacity(0.14) : theme.fieldBackground,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .help(mode == .auto
              ? "Grow the reserved window with the conversation"
              : "Always reserve the ceiling, even for a short prompt")
    }

    private func stepButton(_ symbol: String, delta: Int) -> some View {
        Button {
            stepCeiling(delta)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 11))
        }
        .buttonStyle(.borderless)
        .foregroundStyle(theme.textSecondary)
        .disabled(!canStep(delta))
    }

    private var stepIndex: Int {
        ContextBudget.steps.lastIndex { $0 <= harness.contextCeiling } ?? 0
    }

    private func canStep(_ delta: Int) -> Bool {
        let index = stepIndex + delta
        return index >= 0 && index < ContextBudget.steps.count
    }

    private func stepCeiling(_ delta: Int) {
        let index = min(max(0, stepIndex + delta), ContextBudget.steps.count - 1)
        harness.contextCeiling = ContextBudget.steps[index]
    }

    private func explanation(_ preset: HarnessPreset) -> String {
        guard HarnessStore.ownsContext(preset) else {
            return "\(preset.name) allocates its window when its server starts, so Quanti AI reports it rather than resizing it. Change it in that server's own settings."
        }
        return harness.contextMode == .auto
            ? "Auto sizes num_ctx from the chat you are about to send, so a short chat keeps a small KV cache and the window steps up as the chat grows. Each step reloads the model once, which is why the steps are coarse."
            : "Fixed always asks Ollama for this window, even for a one-line prompt. Auto is usually faster because a smaller KV cache leaves more memory for the weights."
    }
}
