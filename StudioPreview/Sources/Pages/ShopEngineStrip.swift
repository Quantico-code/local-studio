import SwiftUI

/// The three-engine strip at the top of the shop: MLX, Ollama and llama.cpp,
/// each with its real detection state on this Mac.
struct ShopEngineStrip: View {
    @EnvironmentObject private var harness: HarnessStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            ForEach(ShopEngine.allCases) { engine in
                engineCard(engine)
            }
        }
    }

    private func engineCard(_ engine: ShopEngine) -> some View {
        let status = engineStatus(engine)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 7) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color(studioHex: engine.accentHex).opacity(0.16))
                    Image(systemName: engine.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(studioHex: engine.accentHex))
                }
                .frame(width: 24, height: 24)
                VStack(alignment: .leading, spacing: 1) {
                    Text(engine.rawValue)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    HStack(spacing: 4) {
                        Circle().fill(status.color).frame(width: 5, height: 5)
                        Text(status.title)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 4)
            }
            Text(status.detail)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
        .help(engine.summary)
    }

    private func engineStatus(_ engine: ShopEngine) -> (title: String, detail: String, color: Color) {
        switch engine {
        case .mlx:
            if !ShopServers.isAppleSilicon {
                return ("Apple Silicon only", "Downloads work here; MLX runs on Apple Silicon Macs.", theme.warning)
            }
            if ShopServers.findExecutable("mlx_lm.server") != nil {
                return ("Ready", "mlx_lm.server found. Use starts it on port 8081.", theme.positive)
            }
            return ("Server not installed", "Run `pip3 install mlx-lm` to serve MLX snapshots.", theme.warning)
        case .ollama:
            guard let preset = HarnessPreset.find("ollama") else { return ("—", "", theme.textTertiary) }
            switch harness.status(for: preset) {
            case .ready:
                return ("Ready", "\(harness.ollamaModels.count) installed. Ollama pulls land in its own store.", theme.positive)
            case .checking, .unknown:
                return ("Checking…", "Looking for Ollama on this Mac.", theme.textTertiary)
            case .missing, .failed:
                return ("Not reachable", "Start Ollama to pull tags. GGUF files still download.", theme.warning)
            }
        case .llama:
            if ShopServers.findExecutable("llama-server") != nil {
                return ("Ready", "llama-server found. Use launches it on port 8089.", theme.positive)
            }
            return ("Not installed", "GGUF files download now; Use adds them to Ollama when available.", theme.warning)
        }
    }
}
