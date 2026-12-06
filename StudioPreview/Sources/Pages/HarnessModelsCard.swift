import AppKit
import SwiftUI

/// Loads installed Ollama tags into memory and shows what is currently resident.
/// Loading is optional: a chat request carries keep_alive and loads the model too.
struct HarnessModelsCard: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @Environment(\.studioTheme) private var theme

    private var ollamaStatus: HarnessStatus {
        guard let preset = HarnessPreset.find("ollama") else { return .unknown }
        return harness.status(for: preset)
    }

    var body: some View {
        InspectorCard("Installed Ollama models") {
            HStack(spacing: 7) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)
                Text(ollamaSummary)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
                Spacer()
                Button("Harnesses") { store.page = .engines }
                    .buttonStyle(.borderless)
                Button {
                    harness.refreshOllama()
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 10))
                }
                .buttonStyle(.borderless)
                .help("Refresh installed models")
            }

            if case .failed = ollamaStatus {
                Text("Ollama is not answering at \(HarnessFormats.normalizedBase(harness.config(for: HarnessPreset.find("ollama")!).baseURL)). Install it, start it, then refresh.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Link("Download Ollama", destination: URL(string: "https://ollama.com/download")!)
                        .font(theme.fonts.captionMedium)
                    copyButton("brew install ollama", title: "Copy brew command")
                    Spacer()
                }
            } else if case .missing = ollamaStatus {
                Text("Ollama is not reachable. Start it, then refresh this card.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            } else if case .checking = ollamaStatus {
                HStack(spacing: 7) {
                    ProgressView().controlSize(.small)
                    Text("Checking Ollama…")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                }
            } else if case .unknown = ollamaStatus {
                Text("Ollama has not been checked yet. Refresh to see installed models.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if harness.ollamaModels.isEmpty {
                Text("No Ollama models installed yet. Pull one to use it here, or choose Strata, pi or another harness in Harnesses.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    copyButton("ollama pull qwen3:4b", title: "Copy qwen3:4b")
                    if let featured = ModelCatalog.featured?.pullCommand {
                        copyButton(featured, title: "Copy Qwen4 35B")
                    }
                    Spacer()
                }
            } else {
                ForEach(harness.ollamaModels) { model in
                    modelRow(model)
                }
            }

            Divider().overlay(theme.hairline)
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "memorychip")
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textTertiary)
                Text("Load pins an Ollama model in RAM until you unload it. Sending a prompt also loads the model automatically with a 15-minute keep-alive; the first token simply takes longer. Other harnesses keep their models resident in their own server.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let error = harness.lastError {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func modelRow(_ model: OllamaModel) -> some View {
        let loaded = harness.isLoaded(model.name)
        return HStack(spacing: 8) {
            Image(systemName: loaded ? "memorychip.fill" : "internaldrive")
                .font(.system(size: 10))
                .foregroundStyle(loaded ? theme.positive : theme.textTertiary)
                .frame(width: 14)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(model.name)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                    if loaded {
                        Text("IN RAM")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(theme.positive)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(theme.positive.opacity(0.12), in: Capsule())
                    }
                }
                Text("\(MachineInfo.bytes(UInt64(max(0, model.size)))) · \(model.parameterSize) · \(model.quantization) · \(model.family)")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                if let resident = harness.loadedSize(model.name) {
                    Text("Resident \(resident)")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            Spacer(minLength: 8)
            if harness.loadingModel == model.name {
                ProgressView().controlSize(.mini)
            } else if loaded {
                Button("Unload") { harness.unloadOllamaModel(model.name) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            } else {
                Button("Load") { harness.loadOllamaModel(model.name) }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(harness.loadingModel != nil)
            }
            Button {
                harness.selectModel(model.name, harnessID: "ollama")
            } label: {
                Image(systemName: harness.activeID == "ollama" && harness.activeModel == model.name ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 12))
            }
            .buttonStyle(.borderless)
            .foregroundStyle(theme.textSecondary)
            .help("Use \(model.name) for chat")
        }
        .padding(.vertical, 3)
    }

    private var ollamaSummary: String {
        switch ollamaStatus {
        case .ready:
            return "Ollama · \(harness.ollamaModels.count) installed · \(harness.loadedModels.count) in RAM"
        case .checking:
            return "Ollama · checking…"
        case .unknown:
            return "Ollama · not checked"
        case .missing(let detail), .failed(let detail):
            return "Ollama · \(detail)"
        }
    }

    private var statusColor: Color {
        switch ollamaStatus {
        case .ready: return theme.positive
        case .checking: return theme.accent
        case .failed: return theme.critical
        case .missing: return theme.warning
        case .unknown: return theme.textTertiary
        }
    }

    private func copyButton(_ value: String, title: String) -> some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(value, forType: .string)
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .medium))
        }
        .buttonStyle(.borderless)
        .foregroundStyle(theme.textSecondary)
        .help(value)
    }
}
