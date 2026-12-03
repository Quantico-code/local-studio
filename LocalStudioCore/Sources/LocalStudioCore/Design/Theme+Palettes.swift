import SwiftUI

/// Named palettes offered beside Dark and Light. A theme only changes tokens:
/// surfaces, text, positive/warning/critical, one accent and the corner radii.
/// No view knows a palette by name, so adding one never touches view code.
public extension Theme {
    /// Deep indigo surfaces with a violet accent.
    static let midnight = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x0B0E1A),
        sidebarBackground: Color(studioHex: 0x0F1324),
        panelBackground: Color(studioHex: 0x121730),
        cardBackground: Color(studioHex: 0x171C38),
        fieldBackground: Color(studioHex: 0x1D2344),
        accent: Color(studioHex: 0xA78BFA),
        hoverBackground: Color.white.opacity(0.07),
        selectedBackground: Color.white.opacity(0.12),
        hairline: Color.white.opacity(0.09),
        textPrimary: Color(studioHex: 0xF2F1FF, opacity: 0.94),
        textSecondary: Color(studioHex: 0xF2F1FF, opacity: 0.62),
        textTertiary: Color(studioHex: 0xF2F1FF, opacity: 0.40),
        positive: Color(studioHex: 0x5EE2B0),
        warning: Color(studioHex: 0xFBBF24),
        critical: Color(studioHex: 0xFB7185),
        corners: Corners(composer: 22, card: 16, control: 12, badge: 7),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )

    /// Warm charcoal with an amber accent.
    static let ember = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x15100E),
        sidebarBackground: Color(studioHex: 0x1A1412),
        panelBackground: Color(studioHex: 0x1D1714),
        cardBackground: Color(studioHex: 0x241C18),
        fieldBackground: Color(studioHex: 0x2C221E),
        accent: Color(studioHex: 0xF09A5C),
        hoverBackground: Color(studioHex: 0xFFEBDC, opacity: 0.06),
        selectedBackground: Color(studioHex: 0xFFEBDC, opacity: 0.11),
        hairline: Color(studioHex: 0xFFEBDC, opacity: 0.10),
        textPrimary: Color(studioHex: 0xF7EFE7, opacity: 0.93),
        textSecondary: Color(studioHex: 0xF7EFE7, opacity: 0.62),
        textTertiary: Color(studioHex: 0xF7EFE7, opacity: 0.40),
        positive: Color(studioHex: 0x93C46B),
        warning: Color(studioHex: 0xE8B44A),
        critical: Color(studioHex: 0xE0664E),
        corners: Corners(composer: 18, card: 12, control: 9, badge: 6),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )

    /// Cream paper with dark ink and a rust accent.
    static let paper = Theme(
        appearance: .light,
        background: Color(studioHex: 0xF4EFE6),
        sidebarBackground: Color(studioHex: 0xEDE6DA),
        panelBackground: Color(studioHex: 0xF7F3EB),
        cardBackground: Color(studioHex: 0xFFFCF6),
        fieldBackground: Color.white,
        accent: Color(studioHex: 0xB26A3C),
        hoverBackground: Color(studioHex: 0x241E17, opacity: 0.04),
        selectedBackground: Color(studioHex: 0x241E17, opacity: 0.08),
        hairline: Color(studioHex: 0x241E17, opacity: 0.12),
        textPrimary: Color(studioHex: 0x241E17, opacity: 0.92),
        textSecondary: Color(studioHex: 0x241E17, opacity: 0.66),
        textTertiary: Color(studioHex: 0x241E17, opacity: 0.48),
        positive: Color(studioHex: 0x2F7D4F),
        warning: Color(studioHex: 0xA9701A),
        critical: Color(studioHex: 0xB3384A),
        corners: Corners(composer: 26, card: 16, control: 12, badge: 8),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )

    /// Phosphor green on near-black with sharp corners.
    static let terminal = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x07090A),
        sidebarBackground: Color(studioHex: 0x0A0D0E),
        panelBackground: Color(studioHex: 0x0B0F10),
        cardBackground: Color(studioHex: 0x0E1314),
        fieldBackground: Color(studioHex: 0x111718),
        accent: Color(studioHex: 0x2AE38A),
        hoverBackground: Color(studioHex: 0x2AE38A, opacity: 0.07),
        selectedBackground: Color(studioHex: 0x2AE38A, opacity: 0.14),
        hairline: Color(studioHex: 0x2AE38A, opacity: 0.16),
        textPrimary: Color(studioHex: 0xD7FBE8, opacity: 0.94),
        textSecondary: Color(studioHex: 0xD7FBE8, opacity: 0.64),
        textTertiary: Color(studioHex: 0xD7FBE8, opacity: 0.46),
        positive: Color(studioHex: 0x2AE38A),
        warning: Color(studioHex: 0xF2CB5B),
        critical: Color(studioHex: 0xFF6B6B),
        corners: Corners(composer: 6, card: 5, control: 5, badge: 4),
        spacing: .studio,
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )
}

extension Theme.Spacing {
    /// The shared spacing ramp; palettes never change rhythm.
    static let studio = Theme.Spacing(xxs: 4, xs: 8, sm: 12, md: 16, lg: 24, xl: 32)
}
