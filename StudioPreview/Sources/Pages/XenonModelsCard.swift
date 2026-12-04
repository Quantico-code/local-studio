import SwiftUI

/// Xenon entries in the model catalogue. They are recipes, not GGUF weights, so
/// the copy separates the gated code download from the multi-model pipeline and
/// never promises that Prime or Apex fit on this machine.
struct XenonModelsCard: View {
    @EnvironmentObject private var xenon: XenonStore
    @Environment(\.studioTheme) private var theme
    @State private var pendingInstall: XenonTier?

    var body: some View {
        InspectorCard("Xenon-1 · text to 3D") {
            Text("Two gated recipes from quantilimited. Each chains a Qwen3-VL prompt model, a Qwen-Image model and TRELLIS.2-4B. The repositories contain code and tiers.json, not the weights; those download from their own model repositories on the first run.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(xenon.tiers) { tier in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(tier.name)
                            .font(theme.fonts.sectionTitle)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text(xenon.installState(tier))
                            .font(theme.fonts.caption)
                            .foregroundStyle(xenon.installedTierIDs.contains(tier.id) ? theme.positive : theme.textTertiary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(theme.fieldBackground, in: Capsule())
                    }
                    Text("\(tier.promptModel) → \(tier.imageModel) → \(tier.meshModel)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(tier.note)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                    HStack(spacing: 8) {
                        Button("Hugging Face") { xenon.openRepository(tier) }
                        Button("Copy install") { xenon.copySetupCommand(tier) }
                        if !xenon.installedTierIDs.contains(tier.id) {
                            Button("Install…") { pendingInstall = tier }
                                .disabled(!xenon.hardwareSupported || xenon.isStopping)
                        }
                        Spacer()
                        Text("non-commercial licence")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                    .controlSize(.small)
                    Divider().overlay(theme.hairline)
                }
            }

            if !xenon.hardwareSupported {
                Label(xenon.supportNote, systemImage: "exclamationmark.triangle")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let error = xenon.errorMessage {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if xenon.phase == .installing {
                HStack {
                    ProgressView().controlSize(.small)
                    Text("Installing \(xenon.installingTierID ?? "Xenon")…")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                    Spacer()
                    Button("Stop") { xenon.cancel() }
                        .controlSize(.small)
                }
                ForEach(Array(xenon.logs.suffix(5).enumerated()), id: \.offset) { _, line in
                    Text(line)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(2)
                }
            }

            Text("Supported host: Apple Silicon with 24 GB+ unified memory, or Linux with a 24 GB+ CUDA GPU. Intel Macs are not supported by the official pipeline.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .alert(item: $pendingInstall) { tier in
            Alert(
                title: Text("Install \(tier.name)?"),
                message: Text("This downloads the official recipe code and Python dependencies. The Xenon-1 licence is non-commercial and gated; model weights download on the first run. Continue?"),
                primaryButton: .default(Text("Install")) { xenon.install(tier) },
                secondaryButton: .cancel()
            )
        }
        .onAppear { xenon.refreshInstallations() }
    }
}
