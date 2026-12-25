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
        // Launch arguments used by the screenshot harness on CI and by anyone
        // scripting the app:
        //   --page <name>    open directly on a workspace page (rawValue)
        //   --frame x,y,w,h  place the window at a fixed frame, not centred
        let arguments = CommandLine.arguments
        func value(for flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag),
                  arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        if let name = value(for: "--page"),
           let page = WorkspacePage.allCases.first(where: { $0.rawValue.lowercased() == name.lowercased() }) {
            PreviewStore.shared.page = page
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            guard let window = NSApp.windows.first(where: { $0.canBecomeMain }) else { return }
            window.title = "Quanti AI"
            window.setContentSize(NSSize(width: 1320, height: 860))
            if let text = value(for: "--frame") {
                let parts = text.split(separator: ",")
                    .compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
                if parts.count == 4 {
                    window.setFrame(
                        NSRect(x: parts[0], y: parts[1], width: parts[2], height: parts[3]),
                        display: true
                    )
                } else {
                    window.center()
                }
            } else {
                window.center()
            }
            window.makeKeyAndOrderFront(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    /// Leaves nothing behind: model servers this app started are stopped, and
    /// the benchmark's container engine is stopped when this app started it.
    func applicationWillTerminate(_ notification: Notification) {
        QCIBStore.shared.servers.stopAll()
        QCIBStore.shared.stopEngineIfStarted()
    }
}
