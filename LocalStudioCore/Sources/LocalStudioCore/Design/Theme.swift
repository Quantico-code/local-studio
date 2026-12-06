import SwiftUI

/// Design tokens, resolved for the current appearance. Every value is read from
/// `\.studioTheme`; views never hard-code a colour, radius or spring.
public struct Theme: @unchecked Sendable {
    public enum Appearance: String, Sendable {
        case dark
        case light
    }

    public struct Corners: Sendable {
        public let composer: CGFloat
        public let card: CGFloat
        public let control: CGFloat
        public let badge: CGFloat

        public init(composer: CGFloat, card: CGFloat, control: CGFloat, badge: CGFloat) {
            self.composer = composer
            self.card = card
            self.control = control
            self.badge = badge
        }
    }

    public struct Spacing: Sendable {
        public let xxs: CGFloat
        public let xs: CGFloat
        public let sm: CGFloat
        public let md: CGFloat
        public let lg: CGFloat
        public let xl: CGFloat

        public init(xxs: CGFloat, xs: CGFloat, sm: CGFloat, md: CGFloat, lg: CGFloat, xl: CGFloat) {
            self.xxs = xxs
            self.xs = xs
            self.sm = sm
            self.md = md
            self.lg = lg
            self.xl = xl
        }
    }

    public struct Typography: Sendable {
        public var greeting: Font { .system(size: 28, weight: .semibold) }
        public var pageTitle: Font { .system(size: 22, weight: .semibold) }
        public var sectionTitle: Font { .system(size: 15, weight: .semibold) }
        public var body: Font { .system(size: 13, weight: .regular) }
        public var bodyMedium: Font { .system(size: 13, weight: .medium) }
        public var caption: Font { .system(size: 11, weight: .regular) }
        public var captionMedium: Font { .system(size: 11, weight: .medium) }
        public var captionMono: Font { .system(size: 11, weight: .regular, design: .monospaced).monospacedDigit() }
        public var metric: Font { .system(size: 13, weight: .medium, design: .monospaced).monospacedDigit() }
        public var metricLarge: Font { .system(size: 20, weight: .semibold, design: .monospaced).monospacedDigit() }
        public var code: Font { .system(size: 12, weight: .regular, design: .monospaced) }

        public init() {}
    }

    public struct Motion {
        public let standard: Animation
        public let snappy: Animation
        public let playful: Animation

        public init(standard: Animation, snappy: Animation, playful: Animation) {
            self.standard = standard
            self.snappy = snappy
            self.playful = playful
        }

        /// Honours Reduce Motion: movement becomes an instant change.
        public func animation(_ animation: Animation, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : animation
        }
    }

    /// How a palette moves and finishes its chrome. It is theme data, like a
    /// colour, so a view can ask for `character.chrome` without naming a theme.
    /// Still palettes use `.plain`, which leaves the original look untouched.
    public struct Character: Sendable, Equatable {
        /// The finish applied to cards, selections and the composer.
        public enum Chrome: String, Sendable {
            case plain
            /// A soft accent border and shadow.
            case glow
            /// A hairline accent border with technical corner ticks.
            case grid
            /// A wide, low-opacity accent halo.
            case bloom
        }

        public let chrome: Chrome
        /// 0...1: how far entrances travel and how much chrome reacts.
        public let energy: Double
        /// Multiplier on animation duration; below 1 is slower, above 1 quicker.
        public let tempo: Double

        public init(chrome: Chrome = .plain, energy: Double = 0, tempo: Double = 1) {
            self.chrome = chrome
            self.energy = energy
            self.tempo = tempo
        }

        public static let plain = Character()
    }

    public let appearance: Appearance
    public let background: Color
    public let sidebarBackground: Color
    public let panelBackground: Color
    public let cardBackground: Color
    public let fieldBackground: Color
    /// The theme's one prominent colour: send, onboarding buttons, live marks.
    public let accent: Color
    public let hoverBackground: Color
    public let selectedBackground: Color
    public let hairline: Color
    public let textPrimary: Color
    public let textSecondary: Color
    public let textTertiary: Color
    public let positive: Color
    public let warning: Color
    public let critical: Color
    public let corners: Corners
    public let spacing: Spacing
    public let fonts: Typography
    public let motion: Motion
    /// The slow backdrop this palette draws behind chat; `.none` for still themes.
    public let ambient: Ambient
    /// Motion and chrome finish. Defaults to the original still look.
    public var character: Character = .plain

    public var isDark: Bool { appearance == .dark }

    public static let dark = Theme(
        appearance: .dark,
        background: Color(studioHex: 0x0E0F12),
        sidebarBackground: Color(studioHex: 0x121317),
        panelBackground: Color(studioHex: 0x14161A),
        cardBackground: Color(studioHex: 0x191B21),
        fieldBackground: Color(studioHex: 0x1F2229),
        accent: Brand.cyan,
        hoverBackground: Color.white.opacity(0.06),
        selectedBackground: Color.white.opacity(0.10),
        hairline: Color.white.opacity(0.08),
        textPrimary: Color.white.opacity(0.92),
        textSecondary: Color.white.opacity(0.60),
        textTertiary: Color.white.opacity(0.38),
        positive: Brand.mint,
        warning: Color(studioHex: 0xF5B84C),
        critical: Color(studioHex: 0xF25C78),
        corners: Corners(composer: 22, card: 14, control: 10, badge: 7),
        spacing: Spacing(xxs: 4, xs: 8, sm: 12, md: 16, lg: 24, xl: 32),
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )

    public static let light = Theme(
        appearance: .light,
        background: Color(studioHex: 0xF6F6F8),
        sidebarBackground: Color(studioHex: 0xEFEFF3),
        panelBackground: Color(studioHex: 0xF9F9FB),
        cardBackground: Color.white,
        fieldBackground: Color(studioHex: 0xFFFFFF),
        accent: Brand.cyan,
        hoverBackground: Color.black.opacity(0.04),
        selectedBackground: Color.black.opacity(0.07),
        hairline: Color.black.opacity(0.08),
        textPrimary: Color.black.opacity(0.90),
        textSecondary: Color.black.opacity(0.58),
        textTertiary: Color.black.opacity(0.38),
        positive: Color(studioHex: 0x18A96F),
        warning: Color(studioHex: 0xB87810),
        critical: Color(studioHex: 0xC23B55),
        corners: Corners(composer: 22, card: 14, control: 10, badge: 7),
        spacing: Spacing(xxs: 4, xs: 8, sm: 12, md: 16, lg: 24, xl: 32),
        fonts: Typography(),
        motion: Motion(
            standard: .spring(response: 0.35, dampingFraction: 0.82),
            snappy: .spring(response: 0.22, dampingFraction: 0.90),
            playful: .spring(response: 0.45, dampingFraction: 0.65)
        ),
        ambient: .none
    )

    public static func resolve(mode: ThemeMode, system: ColorScheme) -> Theme {
        switch mode {
        case .system: return system == .dark ? .dark : .light
        case .light: return .light
        case .dark: return .dark
        case .midnight: return .midnight
        case .ember: return .ember
        case .paper: return .paper
        case .terminal: return .terminal
        case .inferno: return .inferno
        case .glacier: return .glacier
        case .circuit: return .circuit
        case .arcana: return .arcana
        case .aurora: return .aurora
        case .nebula: return .nebula
        case .sakura: return .sakura
        case .tempest: return .tempest
        case .abyss: return .abyss
        case .neon: return .neon
        }
    }

    /// The border a card, field or selection uses: the plain hairline unless the
    /// palette asks for a lit finish.
    public var chromeBorder: Color {
        character.chrome == .plain ? hairline : accent.opacity(0.22 + 0.10 * character.energy)
    }

    /// A halo for lit palettes; clear for still ones, so shadows cost nothing.
    public var chromeGlow: Color {
        character.chrome == .plain ? .clear : ambient.tint.opacity(0.18 * character.energy)
    }
}
