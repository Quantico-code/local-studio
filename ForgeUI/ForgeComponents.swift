import AppKit
import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

enum ForgePillTone {
    case neutral
    case live
    case good
    case warn
    case bad
    case info

    func color(_ theme: Theme) -> Color {
        switch self {
        case .neutral: return theme.textTertiary
        case .live: return theme.accent
        case .good: return theme.positive
        case .warn: return theme.warning
        case .bad: return theme.critical
        case .info: return Brand.cyan
        }
    }
}

struct ForgePill: View {
    @Environment(\.studioTheme) private var theme
    let text: String
    var tone: ForgePillTone = .neutral
    var filled = false

    init(_ text: String, tone: ForgePillTone = .neutral, filled: Bool = false) {
        self.text = text
        self.tone = tone
        self.filled = filled
    }

    var body: some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .tracking(0.2)
            .foregroundStyle(tone.color(theme))
            .lineLimit(1)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tone.color(theme).opacity(filled ? 0.18 : 0.07), in: Capsule())
            .overlay(Capsule().strokeBorder(tone.color(theme).opacity(0.22), lineWidth: 1))
    }
}

func forgeActorColor(_ actor: ForgeActor, theme: Theme) -> Color {
    switch actor {
    case .freebuff: return theme.accent
    case .qwen: return Brand.violet
    case .flux: return Brand.magenta
    case .trellis: return Brand.cyan
    case .capture: return theme.positive
    }
}

struct ForgeActorChip: View {
    @Environment(\.studioTheme) private var theme
    let actor: ForgeActor
    var showRole = false

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(forgeActorColor(actor, theme: theme))
                .frame(width: 5, height: 5)
            Text(actor.name)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(theme.textSecondary)
            if showRole {
                Text(actor.role)
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(forgeActorColor(actor, theme: theme).opacity(0.08), in: Capsule())
        .overlay(Capsule().strokeBorder(forgeActorColor(actor, theme: theme).opacity(0.18), lineWidth: 1))
    }
}

struct ForgeEngineChip: View {
    @Environment(\.studioTheme) private var theme
    let name: String
    let state: String
    let accent: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(accent)
                .frame(width: 5, height: 5)
            Text(name)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(theme.textSecondary)
            Text(state)
                .font(.system(size: 9))
                .foregroundStyle(theme.textTertiary)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(theme.fieldBackground.opacity(0.7), in: Capsule())
        .overlay(Capsule().strokeBorder(theme.hairline, lineWidth: 1))
        .help("\(name) · \(state)")
    }
}

struct ForgeSectionLabel: View {
    @Environment(\.studioTheme) private var theme
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 9, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(theme.textTertiary)
    }
}

struct ForgeStatusDot: View {
    @Environment(\.studioTheme) private var theme
    let status: ForgeAssetStatus

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 6, height: 6)
            .shadow(color: status == .building ? color.opacity(0.8) : .clear, radius: 4)
    }

    private var color: Color {
        switch status {
        case .queued: return theme.textTertiary
        case .building: return theme.accent
        case .review: return Brand.cyan
        case .needsWork: return theme.warning
        case .accepted: return theme.positive
        case .blocked: return theme.critical
        }
    }
}

func forgeTone(_ verdict: ForgeVerdict) -> ForgePillTone {
    switch verdict {
    case .accepted: return .good
    case .needsWork: return .warn
    case .blocked: return .bad
    }
}

func forgeTone(_ severity: ForgeFindingSeverity) -> ForgePillTone {
    switch severity {
    case .blocking: return .bad
    case .major: return .warn
    case .minor: return .neutral
    }
}

func forgePercent(_ value: Double) -> Int {
    Int((min(1, max(0, value)) * 100).rounded())
}

func forgeColor(_ color: ForgeColor) -> Color {
    Color(.sRGB, red: color.red, green: color.green, blue: color.blue, opacity: 1)
}

struct ForgeMetricBar: View {
    @Environment(\.studioTheme) private var theme
    let label: String
    let value: String
    let fraction: Double

    private var color: Color {
        if fraction >= 0.94 { return theme.positive }
        if fraction >= 0.80 { return theme.warning }
        return theme.critical
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(label)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer(minLength: 4)
                Text(value)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(theme.hairline)
                    Capsule()
                        .fill(color)
                        .frame(width: max(2, proxy.size.width * CGFloat(min(1, max(0, fraction)))))
                }
            }
            .frame(height: 4)
        }
    }
}

struct ForgeThumbnail: View {
    @Environment(\.studioTheme) private var theme
    @ObservedObject var store: ForgeRunStore
    let path: String?
    var height: CGFloat = 150
    var caption: String?
    var selected = false
    var onTap: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [theme.background, theme.panelBackground],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                if let image = store.image(path) {
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .padding(4)
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: "cube.transparent")
                            .font(.system(size: 16, weight: .light))
                        Text("Not rendered")
                            .font(.system(size: 9))
                    }
                    .foregroundStyle(theme.textTertiary)
                }
            }
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    .strokeBorder(selected ? theme.accent : theme.hairline, lineWidth: selected ? 1.5 : 1)
            )

            if let caption {
                Text(caption)
                    .font(.system(size: 10, weight: selected ? .semibold : .regular))
                    .foregroundStyle(selected ? theme.textPrimary : theme.textTertiary)
                    .lineLimit(1)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { onTap?() }
    }
}

struct ForgeKeyValue: View {
    @Environment(\.studioTheme) private var theme
    let label: String
    let value: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            Spacer(minLength: 4)
            Text(value)
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
        }
    }
}
