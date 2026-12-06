import SwiftUI

/// A selectable look. Every case except `system` is a complete token palette
/// (surfaces, text, accent, corner radii); `system` resolves to `dark` or `light`
/// from the Mac's appearance. Raw values are the settings file's on-disk keys, so
/// they must not change when cases are added.
public enum ThemeMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case system
    case light
    case dark
    case midnight
    case ember
    case paper
    case terminal
    case inferno
    case glacier
    case circuit
    case arcana
    case aurora
    case nebula
    case sakura
    case tempest
    case abyss
    case neon

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .midnight: return "Midnight"
        case .ember: return "Ember"
        case .paper: return "Paper"
        case .terminal: return "Terminal"
        case .inferno: return "Inferno"
        case .glacier: return "Glacier"
        case .circuit: return "Circuit"
        case .arcana: return "Arcana"
        case .aurora: return "Aurora"
        case .nebula: return "Nebula"
        case .sakura: return "Sakura"
        case .tempest: return "Tempest"
        case .abyss: return "Abyss"
        case .neon: return "Neon"
        }
    }

    /// One line of copy under the theme menu in Settings.
    public var subtitle: String {
        switch self {
        case .system: return "Follows your Mac's appearance."
        case .light: return "Cool grey surfaces, white cards, cyan accent."
        case .dark: return "Graphite surfaces, soft white text, cyan accent."
        case .midnight: return "Deep indigo surfaces with a violet accent."
        case .ember: return "Warm charcoal with an amber accent."
        case .paper: return "Cream paper, dark ink, rust accent."
        case .terminal: return "Phosphor green on near-black, sharp corners."
        case .inferno: return "Embers rise through warm black."
        case .glacier: return "Snow drifts over glacial blue."
        case .circuit: return "Pulses run through a living grid."
        case .arcana: return "Slow motes and rings of violet light."
        case .aurora: return "Slow ribbons of polar light."
        case .nebula: return "Stars and cloud drift through deep space."
        case .sakura: return "Petals fall through a plum evening."
        case .tempest: return "Rain streaks and far-off lightning."
        case .abyss: return "Bubbles rise through deep water."
        case .neon: return "A synthwave grid under a striped sun."
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .paper: return .light
        case .dark, .midnight, .ember, .terminal: return .dark
        case .inferno, .glacier, .circuit, .arcana, .aurora,
             .nebula, .sakura, .tempest, .abyss, .neon: return .dark
        }
    }

    /// Animated palettes draw a backdrop; still ones only paint tokens. The
    /// Settings menu groups by this, so a new case must answer it deliberately.
    public var isAnimated: Bool {
        switch self {
        case .inferno, .glacier, .circuit, .arcana, .aurora,
             .nebula, .sakura, .tempest, .abyss, .neon: return true
        case .system, .light, .dark, .midnight, .ember, .paper, .terminal: return false
        }
    }
}
