import SwiftUI

/// The second wave of animated palettes. Like the first five they are complete
/// token sets with one `Ambient` descriptor; they also set a `Character`, which
/// changes how the UI moves and finishes rather than only what it paints.
public extension Theme {
    /// Slow clouds and stars in deep space.
    static let nebula = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x080617),
        sidebarBackground: Color(studioHex: 0x0B0820),
        panelBackground: Color(studioHex: 0x0D0A27),
        cardBackground: Color(studioHex: 0x141033),
        fieldBackground: Color(studioHex: 0x1A1540),
        accent: Color(studioHex: 0xB49CFF),
        hoverBackground: Color(studioHex: 0xEDE6FF, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xEDE6FF, opacity: 0.11),
        hairline: Color(studioHex: 0xEDE6FF, opacity: 0.10),
        textPrimary: Color(studioHex: 0xF3EEFF, opacity: 0.94),
        textSecondary: Color(studioHex: 0xF3EEFF, opacity: 0.64),
        textTertiary: Color(studioHex: 0xF3EEFF, opacity: 0.42),
        positive: Color(studioHex: 0x74E8C8),
        warning: Color(studioHex: 0xF2C96B),
        critical: Color(studioHex: 0xFF7BA0),
        corners: Corners(composer: 28, card: 18, control: 13, badge: 9),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.55, dampingFraction: 0.88),
            snappy: .spring(response: 0.38, dampingFraction: 0.92),
            playful: .spring(response: 0.75, dampingFraction: 0.72)
        ),
        ambient: Ambient(
            kind: .nebula,
            tint: Color(studioHex: 0xC8B4FF),
            glow: Color(studioHex: 0x6A5BFF),
            intensity: 0.85,
            speed: 0.42
        ),
        character: Character(chrome: .bloom, energy: 0.8, tempo: 0.7)
    )

    /// Petals drifting through a plum evening.
    static let sakura = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x150C13),
        sidebarBackground: Color(studioHex: 0x190F18),
        panelBackground: Color(studioHex: 0x1D121C),
        cardBackground: Color(studioHex: 0x261823),
        fieldBackground: Color(studioHex: 0x2E1D2B),
        accent: Color(studioHex: 0xFFA6C9),
        hoverBackground: Color(studioHex: 0xFFE3EE, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xFFE3EE, opacity: 0.11),
        hairline: Color(studioHex: 0xFFE3EE, opacity: 0.10),
        textPrimary: Color(studioHex: 0xFFF0F5, opacity: 0.93),
        textSecondary: Color(studioHex: 0xFFF0F5, opacity: 0.62),
        textTertiary: Color(studioHex: 0xFFF0F5, opacity: 0.40),
        positive: Color(studioHex: 0x9FD68A),
        warning: Color(studioHex: 0xF0C272),
        critical: Color(studioHex: 0xFF7288),
        corners: Corners(composer: 24, card: 15, control: 11, badge: 8),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.48, dampingFraction: 0.90),
            snappy: .spring(response: 0.30, dampingFraction: 0.94),
            playful: .spring(response: 0.65, dampingFraction: 0.74)
        ),
        ambient: Ambient(
            kind: .petals,
            tint: Color(studioHex: 0xFFC2D8),
            glow: Color(studioHex: 0xFF7AA8),
            intensity: 0.8,
            speed: 0.6
        ),
        character: Character(chrome: .glow, energy: 0.55, tempo: 0.8)
    )

    /// Rain and distant lightning over a cold coast.
    static let tempest = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x080C12),
        sidebarBackground: Color(studioHex: 0x0A1018),
        panelBackground: Color(studioHex: 0x0C131C),
        cardBackground: Color(studioHex: 0x121B26),
        fieldBackground: Color(studioHex: 0x17222E),
        accent: Color(studioHex: 0x8FB6FF),
        hoverBackground: Color(studioHex: 0xE8F1FF, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xE8F1FF, opacity: 0.12),
        hairline: Color(studioHex: 0xE8F1FF, opacity: 0.10),
        textPrimary: Color(studioHex: 0xE9F1FF, opacity: 0.94),
        textSecondary: Color(studioHex: 0xE9F1FF, opacity: 0.62),
        textTertiary: Color(studioHex: 0xE9F1FF, opacity: 0.40),
        positive: Color(studioHex: 0x6FE0B0),
        warning: Color(studioHex: 0xF2C75B),
        critical: Color(studioHex: 0xFF6E7E),
        corners: Corners(composer: 12, card: 8, control: 6, badge: 4),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.26, dampingFraction: 0.86),
            snappy: .spring(response: 0.16, dampingFraction: 0.92),
            playful: .spring(response: 0.34, dampingFraction: 0.70)
        ),
        ambient: Ambient(
            kind: .rain,
            tint: Color(studioHex: 0xA9C7E8),
            glow: Color(studioHex: 0x4D7CFF),
            intensity: 1,
            speed: 1.35
        ),
        character: Character(chrome: .grid, energy: 1, tempo: 1.3)
    )

    /// Bubbles and caustic light in deep water.
    static let abyss = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x03100F),
        sidebarBackground: Color(studioHex: 0x051514),
        panelBackground: Color(studioHex: 0x061918),
        cardBackground: Color(studioHex: 0x0A2321),
        fieldBackground: Color(studioHex: 0x0D2C29),
        accent: Color(studioHex: 0x52E0C4),
        hoverBackground: Color(studioHex: 0xD8FFF6, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xD8FFF6, opacity: 0.11),
        hairline: Color(studioHex: 0xD8FFF6, opacity: 0.10),
        textPrimary: Color(studioHex: 0xE2FFF6, opacity: 0.94),
        textSecondary: Color(studioHex: 0xE2FFF6, opacity: 0.64),
        textTertiary: Color(studioHex: 0xE2FFF6, opacity: 0.42),
        positive: Color(studioHex: 0x52E0C4),
        warning: Color(studioHex: 0xE9C877),
        critical: Color(studioHex: 0xFF7A8C),
        corners: Corners(composer: 26, card: 16, control: 12, badge: 8),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.62, dampingFraction: 0.92),
            snappy: .spring(response: 0.42, dampingFraction: 0.95),
            playful: .spring(response: 0.85, dampingFraction: 0.80)
        ),
        ambient: Ambient(
            kind: .bubbles,
            tint: Color(studioHex: 0x8FF0DE),
            glow: Color(studioHex: 0x0E7C8C),
            intensity: 0.75,
            speed: 0.45
        ),
        character: Character(chrome: .bloom, energy: 0.45, tempo: 0.55)
    )

    /// A synthwave horizon under a striped sun.
    static let neon = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x07050E),
        sidebarBackground: Color(studioHex: 0x0A0714),
        panelBackground: Color(studioHex: 0x0C0819),
        cardBackground: Color(studioHex: 0x140D24),
        fieldBackground: Color(studioHex: 0x1A1030),
        accent: Color(studioHex: 0xFF4FD8),
        hoverBackground: Color(studioHex: 0xFFE6FA, opacity: 0.07),
        selectedBackground: Color(studioHex: 0xFFE6FA, opacity: 0.13),
        hairline: Color(studioHex: 0xFFE6FA, opacity: 0.12),
        textPrimary: Color(studioHex: 0xFDEFFF, opacity: 0.95),
        textSecondary: Color(studioHex: 0xFDEFFF, opacity: 0.64),
        textTertiary: Color(studioHex: 0xFDEFFF, opacity: 0.42),
        positive: Color(studioHex: 0x4DF0D0),
        warning: Color(studioHex: 0xFFD166),
        critical: Color(studioHex: 0xFF5C7A),
        corners: Corners(composer: 10, card: 7, control: 5, badge: 4),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.30, dampingFraction: 0.78),
            snappy: .spring(response: 0.18, dampingFraction: 0.86),
            playful: .spring(response: 0.42, dampingFraction: 0.62)
        ),
        ambient: Ambient(
            kind: .neon,
            tint: Color(studioHex: 0xFF3DC8),
            glow: Color(studioHex: 0x2EE6FF),
            intensity: 1,
            speed: 1
        ),
        character: Character(chrome: .bloom, energy: 1, tempo: 1.15)
    )
}
