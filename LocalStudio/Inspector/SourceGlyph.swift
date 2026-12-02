import LocalStudioCore
import SwiftUI

/// The small trailing mark that says where a number came from: engine, app-measured,
/// or estimated. Hovering (or VoiceOver) explains the exact source.
struct SourceGlyph: View {
    @Environment(\.studioTheme) private var theme
    let source: MetricSource

    var body: some View {
        Group {
            if let symbol = source.symbolName {
                Image(systemName: symbol)
            } else {
                Text("≈")
            }
        }
        .font(.system(size: 9, weight: .semibold))
        .foregroundStyle(theme.textTertiary)
        .help(source.explanation)
        .accessibilityLabel(source.explanation)
    }
}
