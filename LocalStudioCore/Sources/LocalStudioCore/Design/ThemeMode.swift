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
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light, .paper: return .light
        case .dark, .midnight, .ember, .terminal: return .dark
        }
    }
}
