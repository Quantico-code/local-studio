import SwiftUI

extension Theme {
    var isLit: Bool { character.chrome != .plain }

    /// Page surfaces stay slightly translucent for lit palettes so the window-wide
    /// ambient layer reads behind the UI, not only behind chat.
    var contentBackground: Color {
        isLit ? background.opacity(0.74) : background
    }

    /// The border a card, field or selection uses: the plain hairline unless the
    /// palette asks for a lit finish. Same formula as the app's `chromeBorder`.
    var chromeBorder: Color {
        character.chrome == .plain ? hairline : accent.opacity(0.22 + 0.10 * character.energy)
    }

    /// The animation a theme uses for entrances, scaled by its tempo.
    func entranceAnimation(reduceMotion: Bool) -> Animation? {
        guard !reduceMotion else { return nil }
        return .spring(
            response: 0.42 / max(0.4, character.tempo),
            dampingFraction: 0.84
        )
    }
}
