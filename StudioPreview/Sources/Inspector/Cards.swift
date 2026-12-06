import SwiftUI

enum MetricSource {
    case measured
    case estimated
    case engine

    var label: String {
        switch self {
        case .measured: return "measured"
        case .estimated: return "estimated"
        case .engine: return "engine"
        }
    }

    var symbol: String {
        switch self {
        case .measured: return "ruler"
        case .estimated: return "function"
        case .engine: return "server.rack"
        }
    }
}

struct SourceGlyph: View {
    @Environment(\.studioTheme) private var theme
    let source: MetricSource

    var body: some View {
        Image(systemName: source.symbol)
            .font(.system(size: 8))
            .foregroundStyle(theme.textTertiary)
            .help(source.label)
    }
}

struct InspectorCard<Content: View>: View {
    @Environment(\.studioTheme) private var theme
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.xs) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(theme.textTertiary)
            content
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            theme.cardBackground.opacity(theme.isLit ? 0.82 : 1),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
        .shadow(color: theme.chromeGlow.opacity(0.7), radius: 10, y: 3)
        .overlay(alignment: .topLeading) {
            if theme.character.chrome == .grid {
                CornerTicks()
                    .stroke(theme.accent.opacity(0.45), lineWidth: 1)
                    .frame(width: 10, height: 10)
                    .padding(4)
            }
        }
    }
}

private struct CornerTicks: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}

struct MetricRow: View {
    @Environment(\.studioTheme) private var theme
    let label: String
    let value: String
    var phase: ChatPhase? = nil
    var isActive: Bool = true
    var source: MetricSource? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let phase {
                Image(systemName: phase.symbol)
                    .font(.system(size: 10))
                    .foregroundStyle(isActive ? theme.accent : theme.textTertiary)
                    .frame(width: 14)
                    .help(phase.title)
            }
            Text(label)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            Spacer(minLength: 8)
            Text(value)
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textPrimary)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .layoutPriority(1)
            if let source, value != "—" {
                SourceGlyph(source: source)
            }
        }
    }
}

/// One hardware presentation used by both the Inspector (compact) and Debug
/// (full). Values come from `MachineInfo`, so they are this Mac's real numbers.
struct HardwareCard: View {
    enum Detail {
        case compact
        case full
    }

    @Environment(\.studioTheme) private var theme
    let detail: Detail

    var body: some View {
        InspectorCard("This Mac") {
            Text("\(MachineInfo.model) · \(MachineInfo.chip)")
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Divider().overlay(theme.hairline)
            MetricRow(label: "Chip", value: MachineInfo.chip, source: .measured)
            if detail == .full {
                MetricRow(label: "Model", value: MachineInfo.model, source: .measured)
                MetricRow(label: "CPU cores", value: "\(MachineInfo.cores)", source: .measured)
                MetricRow(label: "Apple silicon", value: MachineInfo.isAppleSilicon ? "yes" : "no", source: .measured)
            }
            MetricRow(label: "Memory", value: MachineInfo.bytes(MachineInfo.memoryBytes), source: .measured)
            MetricRow(label: "OS", value: MachineInfo.os, source: .measured)
            MetricRow(label: "GPU cores", value: "—")
            MetricRow(label: "Metal limit", value: "—")
            if detail == .full {
                MetricRow(label: "User", value: MachineInfo.user, source: .measured)
            }
        }
    }
}
