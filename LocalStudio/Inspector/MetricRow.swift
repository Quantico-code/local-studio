import LocalStudioCore
import SwiftUI

struct MetricRow: View {
    @Environment(\.studioTheme) private var theme
    let label: String
    let value: String
    var phase: MascotPhase? = nil
    var isActive: Bool = true
    var source: MetricSource? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let phase {
                Image(systemName: phase.symbolName)
                    .font(.system(size: 10))
                    .foregroundStyle(isActive ? phase.tint : theme.textTertiary)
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
