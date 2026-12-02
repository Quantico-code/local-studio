import LocalStudioCore
import SwiftUI

struct AppearanceSettingsView: View {
    @Bindable var store: SettingsStore

    var body: some View {
        Form {
            Picker("Theme", selection: $store.values.appearance.theme) {
                ForEach(ThemeMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }
            .pickerStyle(.segmented)

            Section {
                Text("Liquid Glass on macOS 26, Pip, sounds, density and text size arrive with M6 and M12. Every token they use is already defined in the Theme.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
