import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// The live board: one row per handoff, the running row's exact progress, and the
/// detail the agents actually sent. This is the "see what it has been doing" surface.
struct ForgeRunBoard: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        InspectorCard("Run board") {
            if let summary = forge.run.summaryPath, forge.run.phase == .complete || forge.run.phase == .blocked {
                summaryBlock(summary)
                Divider().overlay(theme.hairline)
            }
            if let asset = forge.selectedAsset {
                board(for: asset)
            } else {
                Text("No asset selected.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private func summaryBlock(_ path: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                ForgeSectionLabel("Contact sheet")
                Spacer()
                if let caption = forge.run.summaryCaption {
                    Text(caption)
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textSecondary)
                }
            }
            ForgeThumbnail(store: forge, path: path, height: 240)
            HStack {
                Spacer()
                Button("Reveal run folder") {
                    forge.revealRunFolder()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("Open the folder with every capture, the OBJ and the contact sheet")
            }
        }
    }

    private func board(for asset: ForgeAsset) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(asset.name)
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("\(asset.role) · round \(asset.round) · attempt \(asset.attempt) of \(asset.maxAttempts) · \(asset.form.facets) facets · \(String(format: "%.2f", asset.form.baseWidth)) m base")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 4) {
                    ForgePill(asset.status.title, tone: assetTone(asset.status), filled: true)
                    if let score = asset.score {
                        Text("\(forgePercent(score))% match")
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(score >= 0.9 ? theme.positive : theme.warning)
                    }
                }
            }

            HStack(spacing: 8) {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.hairline)
                        Capsule()
                            .fill(theme.accent.opacity(0.85))
                            .frame(width: max(2, proxy.size.width * CGFloat(asset.progress)))
                    }
                }
                .frame(height: 4)
                Text("\(Int((asset.progress * 100).rounded()))%")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .frame(width: 34, alignment: .trailing)
                Text("\(asset.completedStepCount)/\(asset.steps.count) steps")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(activeLine(for: asset))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                Spacer(minLength: 4)
                if let step = asset.activeStep, step.status == .running, forge.isRunning {
                    ProgressView().controlSize(.small)
                }
            }

            Divider().overlay(theme.hairline).padding(.vertical, 2)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(asset.steps) { step in
                    ForgeStepRow(forge: forge, step: step)
                }
            }
        }
    }

    private func activeLine(for asset: ForgeAsset) -> String {
        if asset.status == .accepted {
            return "Locked. The captures and the OBJ stay in the run folder."
        }
        if asset.status == .blocked {
            return "Held for you. Retry it from the review panel to send it back to Qwen 4."
        }
        if let step = asset.activeStep {
            if step.status == .running {
                let prefix = forge.isRunning ? "" : "Paused at "
                return "\(prefix)\(step.kind.title) · \(forgePercent(step.progress))%"
            }
            return "Next: \(step.kind.title)"
        }
        return "Waiting for the runner."
    }

    private func assetTone(_ status: ForgeAssetStatus) -> ForgePillTone {
        switch status {
        case .queued: return .neutral
        case .building: return .live
        case .review: return .info
        case .needsWork: return .warn
        case .accepted: return .good
        case .blocked: return .bad
        }
    }
}

private struct ForgeStepRow: View {
    @ObservedObject var forge: ForgeRunStore
    let step: ForgeStep
    @Environment(\.studioTheme) private var theme
    @State private var expanded: Bool

    init(forge: ForgeRunStore, step: ForgeStep) {
        self.forge = forge
        self.step = step
        _expanded = State(initialValue: step.kind == .critique || step.kind == .review)
    }

    private var isLive: Bool {
        step.status == .running && forge.isRunning
    }

    private var showsDetail: Bool {
        expanded || step.status == .running || step.status == .failed
    }

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            rail
            VStack(alignment: .leading, spacing: 5) {
                header
                if step.status == .running {
                    HStack(spacing: 7) {
                        ProgressView(value: min(1, max(0, step.progress)))
                            .progressViewStyle(.linear)
                            .tint(forgeActorColor(step.actor, theme: theme))
                        Text("\(forgePercent(step.progress))%")
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.textTertiary)
                            .frame(width: 32, alignment: .trailing)
                        if !isLive {
                            Text("paused")
                                .font(.system(size: 9))
                                .foregroundStyle(theme.textTertiary)
                        }
                    }
                }
                if showsDetail {
                    detail
                }
            }
            .padding(.bottom, 10)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private var rail: some View {
        VStack(spacing: 0) {
            Circle()
                .fill(dotColor)
                .frame(width: 7, height: 7)
                .overlay(Circle().strokeBorder(theme.background, lineWidth: 2))
                .shadow(color: step.status == .running ? dotColor.opacity(0.8) : .clear, radius: 4)
            Rectangle()
                .fill(theme.hairline)
                .frame(width: 1)
                .frame(maxHeight: .infinity)
        }
        .frame(width: 10)
        .padding(.top, 3)
    }

    private var header: some View {
        Button {
            expanded.toggle()
        } label: {
            HStack(spacing: 6) {
                ForgeActorChip(actor: step.actor)
                Text(step.kind.title)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(titleColor)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let duration = step.duration, step.status == .done {
                    Text(String(format: "%.1fs", duration))
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(theme.textTertiary)
                }
                Text(statusText)
                    .font(.system(size: 9))
                    .foregroundStyle(statusColor)
                Image(systemName: showsDetail ? "chevron.down" : "chevron.right")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.textTertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var detail: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(step.detail)
                .font(.system(size: 11))
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)

            if let prompt = step.prompt, !prompt.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForgeSectionLabel("Sent")
                    Text(prompt)
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .padding(7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(theme.fieldBackground.opacity(0.8), in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                                .strokeBorder(theme.hairline, lineWidth: 1)
                        )
                }
            }

            artifactRow
        }
        .padding(.leading, 1)
    }

    @ViewBuilder
    private var artifactRow: some View {
        let images = step.artifacts.filter {
            $0.kind == .concept || $0.kind == .textureSheet || $0.kind == .capture || $0.kind == .contactSheet
        }
        let files = step.artifacts.filter { $0.kind == .proxyMesh }
        if !images.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 6) {
                    ForEach(images) { artifact in
                        ForgeThumbnail(
                            store: forge,
                            path: artifact.path,
                            height: 86,
                            caption: artifact.label,
                            selected: artifact.path == forge.selectedCapture?.path,
                            onTap: artifact.kind == .capture ? {
                                if let path = artifact.path { forge.selectCapture(path: path) }
                            } : nil
                        )
                        .frame(width: 114)
                    }
                }
                .padding(.vertical, 1)
            }
        }
        ForEach(files) { artifact in
            HStack(spacing: 6) {
                Image(systemName: "cube.transparent")
                    .font(.system(size: 10))
                    .foregroundStyle(Brand.cyan)
                Text(artifact.label)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textSecondary)
                Text(artifact.caption)
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
                Spacer(minLength: 4)
                if let path = artifact.path {
                    Text(URL(fileURLWithPath: path).lastPathComponent)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                    Button {
                        forge.reveal(path: path)
                    } label: {
                        Image(systemName: "folder")
                            .font(.system(size: 10))
                    }
                    .buttonStyle(.plain)
                    .help("Reveal \(artifact.label) in Finder")
                }
            }
            .padding(6)
            .background(theme.fieldBackground.opacity(0.55), in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
        }
    }

    private var dotColor: Color {
        switch step.status {
        case .pending: return theme.textTertiary
        case .running: return isLive ? forgeActorColor(step.actor, theme: theme) : theme.textTertiary
        case .done: return theme.positive
        case .failed: return theme.critical
        case .skipped: return theme.textTertiary
        }
    }

    private var titleColor: Color {
        step.status == .pending ? theme.textTertiary : theme.textPrimary
    }

    private var statusColor: Color {
        switch step.status {
        case .pending: return theme.textTertiary
        case .running: return isLive ? forgeActorColor(step.actor, theme: theme) : theme.textTertiary
        case .done: return theme.positive
        case .failed: return theme.critical
        case .skipped: return theme.textTertiary
        }
    }

    private var statusText: String {
        switch step.status {
        case .pending: return "queued"
        case .running: return isLive ? "working" : "paused"
        case .done: return "done"
        case .failed: return "failed"
        case .skipped: return "skipped"
        }
    }
}
