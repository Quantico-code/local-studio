import AppKit
import LocalStudioCore
import SwiftUI

struct AdvancedSettingsView: View {
    let environment: AppEnvironment

    var body: some View {
        Form {
            Section("Version") {
                LabeledContent("Local Studio", value: AppIdentity.versionDescription)
            }

            Section("Storage") {
                LabeledContent("Support folder") {
                    Text(environment.paths.supportDirectory.path)
                        .font(.caption.monospaced())
                        .textSelection(.enabled)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                HStack {
                    Button("Reveal support folder") {
                        NSWorkspace.shared.activateFileViewerSelecting([environment.paths.supportDirectory])
                    }
                    Button("Reveal settings file") {
                        NSWorkspace.shared.activateFileViewerSelecting([environment.paths.settingsURL])
                    }
                }
            }

            Section("Diagnostics") {
                Text("The Debug page (ladybug in the sidebar footer) shows hardware, database and live app memory.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
