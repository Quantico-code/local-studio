import SwiftUI

/// Palettes that move. They use the same tokens as every other theme and add one
/// `Ambient` description; the renderer lives in the app target and knows only
/// kinds, tints and speed, so a palette still never touches view code.
public extension Theme {
    /// Embers rising through warm black.
    static let inferno = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x140B08),
        sidebarBackground: Color(studioHex: 0x180D09),
        panelBackground: Color(studioHex: 0x1B0F0B),
        cardBackground: Color(studioHex: 0x241512),
        fieldBackground: Color(studioHex: 0x2C1A16),
        accent: Color(studioHex: 0xFF8A4C),
        hoverBackground: Color(studioHex: 0xFFD9C2, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xFFD9C2, opacity: 0.11),
        hairline: Color(studioHex: 0xFFD9C2, opacity: 0.10),
        textPrimary: Color(studioHex: 0xFFF1E8, opacity: 0.93),
        textSecondary: Color(studioHex: 0xFFF1E8, opacity: 0.62),
        textTertiary: Color(studioHex: 0xFFF1E8, opacity: 0.40),
        positive: Color(studioHex: 0x9BD37A),
        warning: Color(studioHex: 0xF2C14E),
        critical: Color(studioHex: 0xFF6B5E),
        corners: Corners(composer: 16, card: 11, control: 8, badge: 6),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: Ambient(
            kind: .embers,
            tint: Color(studioHex: 0xFF7A3C),
            glow: Color(studioHex: 0xFF2E12),
            intensity: 1,
            speed: 1
        ),
        character: Character(chrome: .bloom, energy: 1, tempo: 1)
    )

    /// Snow drifting over glacial blue.
    static let glacier = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x081318),
        sidebarBackground: Color(studioHex: 0x0B171D),
        panelBackground: Color(studioHex: 0x0D1A21),
        cardBackground: Color(studioHex: 0x12232C),
        fieldBackground: Color(studioHex: 0x172B35),
        accent: Color(studioHex: 0x7FE3FF),
        hoverBackground: Color(studioHex: 0xE6F7FF, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xE6F7FF, opacity: 0.11),
        hairline: Color(studioHex: 0xE6F7FF, opacity: 0.10),
        textPrimary: Color(studioHex: 0xE6F7FF, opacity: 0.94),
        textSecondary: Color(studioHex: 0xE6F7FF, opacity: 0.64),
        textTertiary: Color(studioHex: 0xE6F7FF, opacity: 0.42),
        positive: Color(studioHex: 0x63E0C0),
        warning: Color(studioHex: 0xF0CE6A),
        critical: Color(studioHex: 0xFF7A8A),
        corners: Corners(composer: 22, card: 16, control: 12, badge: 8),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: Ambient(
            kind: .snow,
            tint: Color(studioHex: 0xDFF6FF),
            glow: Color(studioHex: 0x74C8FF),
            intensity: 0.9,
            speed: 0.7
        ),
        character: Character(chrome: .glow, energy: 0.6, tempo: 0.65)
    )

    /// Pulses running through a living grid.
    static let circuit = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x05090C),
        sidebarBackground: Color(studioHex: 0x071015),
        panelBackground: Color(studioHex: 0x081317),
        cardBackground: Color(studioHex: 0x0B1B20),
        fieldBackground: Color(studioHex: 0x0E2228),
        accent: Color(studioHex: 0x3BF0C4),
        hoverBackground: Color(studioHex: 0x3BF0C4, opacity: 0.07),
        selectedBackground: Color(studioHex: 0x3BF0C4, opacity: 0.13),
        hairline: Color(studioHex: 0x3BF0C4, opacity: 0.16),
        textPrimary: Color(studioHex: 0xD9FFF4, opacity: 0.94),
        textSecondary: Color(studioHex: 0xD9FFF4, opacity: 0.62),
        textTertiary: Color(studioHex: 0xD9FFF4, opacity: 0.40),
        positive: Color(studioHex: 0x3BF0C4),
        warning: Color(studioHex: 0xF2D45B),
        critical: Color(studioHex: 0xFF6B7A),
        corners: Corners(composer: 14, card: 8, control: 6, badge: 4),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: Ambient(
            kind: .circuit,
            tint: Color(studioHex: 0x3BF0C4),
            glow: Color(studioHex: 0x2E9BFF),
            intensity: 1,
            speed: 1.1
        ),
        character: Character(chrome: .grid, energy: 1, tempo: 1.25)
    )

    /// Slow motes and rings of violet light.
    static let arcana = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x0C0716),
        sidebarBackground: Color(studioHex: 0x100A1D),
        panelBackground: Color(studioHex: 0x120C22),
        cardBackground: Color(studioHex: 0x191130),
        fieldBackground: Color(studioHex: 0x201640),
        accent: Color(studioHex: 0xC9A6FF),
        hoverBackground: Color(studioHex: 0xF6EFFF, opacity: 0.07),
        selectedBackground: Color(studioHex: 0xF6EFFF, opacity: 0.12),
        hairline: Color(studioHex: 0xF6EFFF, opacity: 0.10),
        textPrimary: Color(studioHex: 0xF6EFFF, opacity: 0.94),
        textSecondary: Color(studioHex: 0xF6EFFF, opacity: 0.64),
        textTertiary: Color(studioHex: 0xF6EFFF, opacity: 0.42),
        positive: Color(studioHex: 0x74E8B8),
        warning: Color(studioHex: 0xF6C761),
        critical: Color(studioHex: 0xFF7BA8),
        corners: Corners(composer: 30, card: 18, control: 13, badge: 9),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: Ambient(
            kind: .arcana,
            tint: Color(studioHex: 0xD3B4FF),
            glow: Color(studioHex: 0xFF6FD8),
            intensity: 1,
            speed: 0.55
        ),
        character: Character(chrome: .bloom, energy: 0.5, tempo: 0.6)
    )

    /// Slow ribbons of polar light.
    static let aurora = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x050B10),
        sidebarBackground: Color(studioHex: 0x071017),
        panelBackground: Color(studioHex: 0x08131B),
        cardBackground: Color(studioHex: 0x0C1A24),
        fieldBackground: Color(studioHex: 0x10212C),
        accent: Color(studioHex: 0x6FF2C4),
        hoverBackground: Color(studioHex: 0xE9FBF6, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xE9FBF6, opacity: 0.11),
        hairline: Color(studioHex: 0xE9FBF6, opacity: 0.10),
        textPrimary: Color(studioHex: 0xE9FBF6, opacity: 0.94),
        textSecondary: Color(studioHex: 0xE9FBF6, opacity: 0.64),
        textTertiary: Color(studioHex: 0xE9FBF6, opacity: 0.42),
        positive: Color(studioHex: 0x6FF2C4),
        warning: Color(studioHex: 0xF0D070),
        critical: Color(studioHex: 0xFF7C8E),
        corners: Corners(composer: 26, card: 16, control: 12, badge: 8),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: Ambient(
            kind: .aurora,
            tint: Color(studioHex: 0x62F2C0),
            glow: Color(studioHex: 0x8B7DFF),
            intensity: 0.9,
            speed: 0.5
        ),
        character: Character(chrome: .glow, energy: 0.75, tempo: 0.8)
    )
}
