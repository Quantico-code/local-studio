import SwiftUI

public enum ThemeMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case dark
    case light
    case system

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        case .system: return "System"
        }
    }

    public var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}
