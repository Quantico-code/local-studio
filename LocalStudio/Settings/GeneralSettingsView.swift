import LocalStudioCore
import SwiftUI

struct GeneralSettingsView: View {
    @Bindable var store: SettingsStore
    @State private var confirmingReset = false

    var body: some View {
        Form {
            Picker("Default mode", selection: $store.values.general.defaultMode) {
                ForEach(ChatMode.allCases) { mode in
                    Text(mode.title).tag(mode)
                }
            }

            Picker("Unload an idle model", selection: $store.values.general.idleUnloadMinutes) {
                Text("After 5 minutes").tag(5)
                Text("After 15 minutes").tag(15)
                Text("After 30 minutes").tag(30)
                Text("After 1 hour").tag(60)
                Text("Never").tag(0)
            }

            Picker("Send with", selection: $store.values.general.sendKey) {
                ForEach(SendKey.allCases) { key in
                    Text(key.title).tag(key)
                }
            }

            Section {
                Text("These defaults are saved now and take effect when chat and engine loading arrive in M1.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Button("Reset all settings…", role: .destructive) {
                    confirmingReset = true
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Reset every setting to its default?",
            isPresented: $confirmingReset
        ) {
            Button("Reset settings", role: .destructive) {
                store.resetToDefaults()
            }
        } message: {
            Text("This does not touch chats, models or downloaded files.")
        }
    }
}
