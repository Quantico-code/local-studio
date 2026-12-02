import LocalStudioCore
import SwiftUI

struct SettingsView: View {
    @Environment(AppEnvironment.self) private var environment

    var body: some View {
        TabView {
            GeneralSettingsView(store: environment.settings)
                .tabItem { Label("General", systemImage: "gearshape") }
            AppearanceSettingsView(store: environment.settings)
                .tabItem { Label("Appearance", systemImage: "paintpalette") }
            AdvancedSettingsView(environment: environment)
                .tabItem { Label("Advanced", systemImage: "slider.horizontal.3") }
        }
        .frame(width: 540, height: 420)
        .preferredColorScheme(environment.settings.values.appearance.theme.colorScheme)
        .studioTheme(environment.settings.values.appearance.theme)
    }
}
