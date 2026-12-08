import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// The queue across both rounds. It is the answer to "what is left?", separate from
/// the run board's "what is happening right now?".
struct ForgeAssetRail: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    private var rounds: [Int] {
        Array(1...max(1, forge.run.direction.roundCount))
    }

    var body: some View {
        InspectorCard("Queue") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(rounds, id: \.self) { round in
                    let assets = forge.run.assets.filter { $0.round == round }
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            ForgeSectionLabel("Round \(round)")
                            Spacer()
                            Text("\(assets.filter { $0.status == .accepted }.count)/\(assets.count) locked")
                                .font(.system(size: 9, design: .monospaced))
                                .foregroundStyle(theme.textTertiary)
                        }
                        ForEach(assets) { asset in
                            assetRow(asset)
                        }
                    }
                }
            }

            Divider().overlay(theme.hairline).padding(.vertical, 2)

            ForgeKeyValue(label: "Mean match", value: forge.run.averageScore.map { "\(forgePercent($0))%" } ?? "—")
            ForgeKeyValue(label: "Reviews issued", value: "\(forge.run.assets.reduce(0) { $0 + $1.reviews.count })")
            ForgeKeyValue(label: "Findings issued", value: "\(forge.run.totalFindings)")
            ForgeKeyValue(label: "Engine calls", value: "stood in locally")

            Text("Selecting an asset stops the board from following the active build.")
                .font(.system(size: 9))
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func assetRow(_ asset: ForgeAsset) -> some View {
        let selected = asset.id == forge.selectedAsset?.id
        return Button {
            forge.select(assetID: asset.id)
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .top, spacing: 7) {
                    ForgeStatusDot(status: asset.status)
                        .padding(.top, 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(asset.name)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(selected ? theme.textPrimary : theme.textSecondary)
                            .lineLimit(1)
                        Text("\(asset.role) · rev \(asset.attempt) of \(asset.maxAttempts)")
                            .font(.system(size: 9))
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(1)
                    }
                    Spacer(minLength: 2)
                    VStack(alignment: .trailing, spacing: 2) {
                        if let score = asset.score {
                            Text("\(forgePercent(score))%")
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(asset.status == .accepted ? theme.positive : theme.textSecondary)
                        } else {
                            Text("—")
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(theme.textTertiary)
                        }
                        Text(shortStatus(asset.status))
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(theme.textTertiary)
                    }
                }
                if asset.status == .building || asset.status == .review || asset.status == .needsWork {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Capsule().fill(theme.hairline)
                            Capsule()
                                .fill(forgeActorColor(.qwen, theme: theme).opacity(0.8))
                                .frame(width: max(2, proxy.size.width * CGFloat(asset.progress)))
                        }
                    }
                    .frame(height: 3)
                    .padding(.leading, 13)
                }
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(
                selected ? theme.selectedBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("\(asset.name) · \(asset.briefLine)")
    }

    private func shortStatus(_ status: ForgeAssetStatus) -> String {
        switch status {
        case .queued: return "queued"
        case .building: return "building"
        case .review: return "review"
        case .needsWork: return "revision"
        case .accepted: return "locked"
        case .blocked: return "blocked"
        }
    }
}

/// The director/agent feed. Newest first, so the latest handoff is always at the
/// top without scroll management.
struct ForgeActivityFeed: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        InspectorCard("Activity") {
            HStack {
                ForgeSectionLabel("Newest first")
                Spacer()
                Text("\(forge.run.log.count) entries")
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(forge.run.log.reversed().prefix(80))) { entry in
                        entryRow(entry)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
            }
            .frame(height: 238)
        }
    }

    private func entryRow(_ entry: ForgeLogEntry) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Circle()
                .fill(forgeActorColor(entry.actor, theme: theme))
                .frame(width: 4, height: 4)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    Text(entry.actor.name)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(forgeActorColor(entry.actor, theme: theme))
                    Text(entry.date, style: .time)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(theme.textTertiary)
                    if entry.tone != .info {
                        Circle()
                            .fill(entry.tone == .good ? theme.positive : theme.warning)
                            .frame(width: 3, height: 3)
                    }
                }
                Text(entry.message)
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
