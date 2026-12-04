import SwiftUI

extension Theme {
    var isLit: Bool { character.chrome != .plain }

    /// Page surfaces stay slightly translucent for lit palettes so the window-wide
    /// ambient layer reads behind the UI, not only behind chat.
    var contentBackground: Color {
        isLit ? background.opacity(0.74) : background
    }

    /// A card border that follows the palette's finish.
    var cardBorder: Color {
        character.chrome == .plain ? hairline : accent.opacity(0.16 + 0.14 * character.energy)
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
