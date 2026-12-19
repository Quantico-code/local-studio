import AppKit
import SwiftUI

@main
struct StudioPreviewApp: App {
    @NSApplicationDelegateAdaptor(PreviewAppDelegate.self) private var delegate
    @ObservedObject private var store = PreviewStore.shared
    @ObservedObject private var features = FeatureStore.shared
    @ObservedObject private var telemetry = TelemetryStore.shared
    @ObservedObject private var xenon = XenonStore.shared
    @ObservedObject private var harness = HarnessStore.shared
    /// One Forge run per process, shared by every window so two windows cannot
    /// tick the same asset or write the same run folder.
    @StateObject private var forge = ForgeRunStore(
        root: ForgeStorage.applicationRoot(appName: "Quanti AI")
    )

    var body: some Scene {
        WindowGroup {
            WindowShell()
                .environmentObject(store)
                .environmentObject(features)
                .environmentObject(telemetry)
                .environmentObject(xenon)
                .environmentObject(harness)
                .environmentObject(forge)
        }
        .commands { commands }

        Settings {
            SettingsView()
                .environmentObject(store)
        }
    }

    @CommandsBuilder
    private var commands: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Chat") { store.newChat() }
                .keyboardShortcut("n", modifiers: .command)
        }
        CommandMenu("Workspace") {
            Button("Inspector") {
                withAnimation { store.toggleInspector() }
            }
            .keyboardShortcut("i", modifiers: [.option, .command])

            Button("Preview Panel") {
                withAnimation { store.togglePreview() }
            }
            .keyboardShortcut("p", modifiers: [.option, .command])

            Divider()

            Button("Chat") { store.page = .chat }
                .keyboardShortcut("1", modifiers: .command)
            Button("Agents") { store.page = .agents }
                .keyboardShortcut("2", modifiers: .command)
            Button("Models") { store.page = .models }
                .keyboardShortcut("3", modifiers: .command)
            Button("Debug") { store.page = .debug }
                .keyboardShortcut("4", modifiers: .command)
        }
        CommandMenu("Theme") {
            ForEach(ThemeMode.allCases) { mode in
                Button(mode.title) {
                    withAnimation { store.themeMode = mode }
                }
            }
        }
        CommandGroup(replacing: .help) {
            Button("Quanti AI Help") { store.page = .help }
                .keyboardShortcut("?", modifiers: .command)
        }
    }
}

final class PreviewAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        if let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let icon = NSImage(contentsOf: url) {
            NSApp.applicationIconImage = icon
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            guard let window = NSApp.windows.first(where: { $0.canBecomeMain }) else { return }
            window.title = "Quanti AI"
            window.setContentSize(NSSize(width: 1320, height: 860))
            window.center()
            window.makeKeyAndOrderFront(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
