import SwiftUI

/// The real Xenon runner. It only becomes runnable after the gated recipe and
/// its Python environment are installed; on this Intel Mac the card explains why
/// it cannot start instead of pretending a model ran.
struct XenonPipelineCard: View {
    @EnvironmentObject private var xenon: XenonStore
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        InspectorCard("Text to 3D · Xenon-1") {
            HStack(spacing: 8) {
                Picker("Tier", selection: $xenon.selectedTierID) {
                    ForEach(xenon.tiers) { tier in
                        Text(tier.name).tag(tier.id)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 280)
                Spacer()
                statusChip
            }

            Text("\(xenon.selectedTier.promptModel) → \(xenon.selectedTier.imageModel) → \(xenon.selectedTier.meshModel). The repositories are gated and non-commercial; Local Studio does not bundle their code or weights.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(alignment: .top, spacing: 8) {
                TextEditor(text: $xenon.prompt)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textPrimary)
                    .frame(height: 46)
                    .padding(5)
                    .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                            .strokeBorder(theme.hairline, lineWidth: 1)
                    )
                    .disabled(xenon.phase == .running || xenon.phase == .installing)
                VStack(spacing: 5) {
                    Button(xenon.isStopping ? "Stopping…" : xenon.runningTierID == nil ? "Run pipeline" : "Cancel") {
                        if xenon.runningTierID == nil { xenon.run() } else { xenon.cancel() }
                    }
                    .controlSize(.small)
                    .disabled(
                        xenon.phase == .installing || xenon.isStopping ||
                        (xenon.runningTierID == nil &&
                         (!xenon.hardwareSupported || !xenon.installedTierIDs.contains(xenon.selectedTierID)))
                    )
                    Button("Models") { store.page = .models }
                        .controlSize(.small)
                }
            }

            if !xenon.hardwareSupported {
                Label(xenon.supportNote, systemImage: "exclamationmark.triangle")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !xenon.installedTierIDs.contains(xenon.selectedTierID) {
                Text("The selected tier is not installed. Open Models to read the licence and install it.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            if xenon.phase == .running || xenon.phase == .installing {
                ProgressView()
                    .controlSize(.small)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let metrics = xenon.metrics {
                metricsView(metrics)
            }

            if let error = xenon.errorMessage {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !xenon.logs.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text("LOG")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(0.7)
                        .foregroundStyle(theme.textTertiary)
                    ForEach(Array(xenon.logs.suffix(4).enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(2)
                    }
                }
            }
        }
        .onAppear { xenon.refreshInstallations() }
    }

    @ViewBuilder
    private var statusChip: some View {
        let installed = xenon.installedTierIDs.contains(xenon.selectedTierID)
        Text(installed ? "installed" : xenon.phase == .running ? "running" : "not installed")
            .font(theme.fonts.caption)
            .foregroundStyle(installed ? theme.positive : theme.textTertiary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(theme.fieldBackground, in: Capsule())
    }

    @ViewBuilder
    private func metricsView(_ metrics: XenonMetrics) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider().overlay(theme.hairline)
            if metrics.totalSeconds > 0 {
                VStack(spacing: 4) {
                    StageBar(
                        label: "prompt",
                        value: metrics.tokenSeconds.map { String(format: "%.2fs", $0) } ?? "—",
                        fraction: (metrics.tokenSeconds ?? 0) / metrics.totalSeconds,
                        color: theme.accent
                    )
                    StageBar(
                        label: "image",
                        value: metrics.imageSummary,
                        fraction: (metrics.imageSeconds ?? 0) / metrics.totalSeconds,
                        color: theme.warning
                    )
                    StageBar(
                        label: "mesh",
                        value: metrics.meshSummary,
                        fraction: (metrics.meshSeconds ?? 0) / metrics.totalSeconds,
                        color: theme.positive
                    )
                }
            }
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], alignment: .leading, spacing: 5) {
                value("Tokens", metrics.tokens.map(String.init) ?? "not exposed")
                value("Token speed", metrics.tokensPerSecond.map { String(format: "%.2f tok/s", $0) } ?? "not exposed")
                value("Prompt stage", metrics.tokenSeconds.map { String(format: "%.2f s", $0) } ?? "—")
                value("Image stage", metrics.imageSummary)
                value("Mesh stage", metrics.meshSummary)
                value("Total", String(format: "%.1f s", metrics.totalSeconds))
                value("PNG", metrics.imageBytes > 0 ? MachineInfo.bytes(UInt64(metrics.imageBytes)) : "—")
                value("GLB", metrics.glbBytes > 0 ? MachineInfo.bytes(UInt64(metrics.glbBytes)) : "—")
            }
            Text(metrics.prompt)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let image = xenon.image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 230)
                    .clipShape(RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                            .strokeBorder(theme.cardBorder, lineWidth: 1)
                    )
            }
            HStack(spacing: 8) {
                Button("Reveal PNG") { xenon.openImage() }
                    .disabled(metrics.imagePath == nil)
                Button("Reveal GLB") { xenon.openMesh() }
                    .disabled(metrics.glbPath == nil)
            }
            .controlSize(.small)
            Text("The generated GLB is a real file written by the installed pipeline. The viewport above is still the separate sample ridge blockout.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func value(_ label: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            Spacer(minLength: 2)
            Text(text)
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
