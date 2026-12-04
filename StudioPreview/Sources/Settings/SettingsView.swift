import SwiftUI

/// A custom Settings window so the shell can use a real sidebar and the full
/// appearance preview on macOS 12 (TabView's settings style is cramped there).
struct SettingsView: View {
    enum Tab: String, CaseIterable, Identifiable {
        case general
        case appearance
        case advanced

        var id: String { rawValue }

        var title: String {
            switch self {
            case .general: return "General"
            case .appearance: return "Appearance"
            case .advanced: return "Advanced"
            }
        }

        var symbol: String {
            switch self {
            case .general: return "gearshape"
            case .appearance: return "paintpalette"
            case .advanced: return "slider.horizontal.3"
            }
        }
    }

    @EnvironmentObject private var store: PreviewStore
    @Environment(\.colorScheme) private var systemScheme
    @State private var tab: Tab = .appearance

    private var theme: Theme {
        Theme.resolve(mode: store.themeMode, system: systemScheme)
    }

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(Tab.allCases) { item in
                    Button {
                        tab = item
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: item.symbol)
                                .font(.system(size: 12))
                                .frame(width: 16)
                            Text(item.title)
                                .font(theme.fonts.body)
                            Spacer(minLength: 0)
                        }
                        .foregroundStyle(tab == item ? theme.textPrimary : theme.textSecondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(
                            tab == item ? theme.selectedBackground : Color.clear,
                            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
                Text("Local Studio Shell\npreview 0.1")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 9)
            }
            .padding(10)
            .frame(width: 154)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(theme.sidebarBackground)

            Divider().overlay(theme.hairline)

            Group {
                switch tab {
                case .general:
                    GeneralSettings()
                case .appearance:
                    AppearanceSettings()
                case .advanced:
                    AdvancedSettings()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 660, height: 500)
        .background(theme.background)
        .environment(\.studioTheme, theme)
        .preferredColorScheme(store.themeMode.colorScheme)
    }
}

private struct GeneralSettings: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var confirmingReset = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                Text("General")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)

                field("Default mode") {
                    Picker("", selection: $store.defaultMode) {
                        ForEach(ChatMode.allCases) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                }

                field("Unload an idle model") {
                    Picker("", selection: $store.idleUnload) {
                        Text("After 5 minutes").tag(5)
                        Text("After 15 minutes").tag(15)
                        Text("After 30 minutes").tag(30)
                        Text("After 1 hour").tag(60)
                        Text("Never").tag(0)
                    }
                    .labelsHidden()
                    .frame(maxWidth: 240)
                }

                field("Send with") {
                    Picker("", selection: $store.sendWithReturn) {
                        Text("⌘↩").tag(false)
                        Text("↩").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(maxWidth: 160)
                }

                Text("These preferences are stored by the preview shell. The full app saves them to its settings file and applies them to chat and engine loading.")
                    .font(.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)

                Divider().overlay(theme.hairline)

                Button("Reset all settings…") { confirmingReset = true }
                    .foregroundStyle(theme.critical)
            }
            .padding(18)
        }
        .background(theme.contentBackground)
        .confirmationDialog(
            "Reset every setting to its default?",
            isPresented: $confirmingReset
        ) {
            Button("Reset settings", role: .destructive) { store.resetSettings() }
        } message: {
            Text("This does not touch chats, themes on disk or imported models.")
        }
    }

    private func field<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
            content()
        }
    }
}

private struct AdvancedSettings: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                Text("Advanced")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)

                InspectorCard("Version") {
                    MetricRow(label: "Local Studio Shell", value: "0.1 · preview")
                    MetricRow(label: "Bundle", value: "com.localstudio.shell.preview")
                    MetricRow(label: "Built for", value: "macOS 12 or later")
                    MetricRow(label: "App memory", value: MachineInfo.bytes(MachineInfo.footprintBytes), source: .measured)
                }

                InspectorCard("Storage") {
                    MetricRow(label: "Theme preference", value: "UserDefaults")
                    MetricRow(label: "Database", value: "not opened")
                    MetricRow(label: "Models", value: "\(store.library.count) in the sample library")
                    Text("The shell never writes to the app's real support folder, so it cannot disturb an installed Local Studio.")
                        .font(.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                InspectorCard("Diagnostics") {
                    Text("The Debug page (ladybug in the sidebar footer) shows this Mac's measured hardware, the shell's app memory and every event the shell produced.")
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(18)
        }
        .background(theme.contentBackground)
    }
}
