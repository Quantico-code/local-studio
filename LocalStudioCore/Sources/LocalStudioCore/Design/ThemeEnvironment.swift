import SwiftUI

private struct StudioThemeKey: EnvironmentKey {
    static let defaultValue: Theme = .dark
}

public extension EnvironmentValues {
    var studioTheme: Theme {
        get { self[StudioThemeKey.self] }
        set { self[StudioThemeKey.self] = newValue }
    }
}

private struct StudioThemeModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let mode: ThemeMode

    func body(content: Content) -> some View {
        content.environment(\.studioTheme, Theme.resolve(mode: mode, system: colorScheme))
    }
}

public extension View {
    /// Injects the resolved token set for the chosen theme mode.
    func studioTheme(_ mode: ThemeMode) -> some View {
        modifier(StudioThemeModifier(mode: mode))
    }
}
