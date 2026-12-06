import LocalStudioCore
import SwiftUI

struct InspectorCard<Content: View>: View {
    @Environment(\.studioTheme) private var theme
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        if theme.character.chrome == .plain {
            card
        } else {
            card.shadow(color: theme.chromeGlow.opacity(0.6), radius: 10, y: 3)
        }
    }

    /// The card without its halo, so a still palette never attaches a shadow pass
    /// whose colour is clear anyway.
    private var card: some View {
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
            theme.cardBackground,
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }
}
