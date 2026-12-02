import AppKit
import LocalStudioCore
import SwiftUI

@main
@MainActor
struct LocalStudioApp: App {
    @NSApplicationDelegateAdaptor(TerminationDelegate.self) private var terminationDelegate
    @State private var environment = AppEnvironment.live()

    var body: some Scene {
        let environment = self.environment
        WindowGroup {
            WindowShell()
                .environment(environment)
                .frame(minWidth: 900, minHeight: 600)
                .task { await environment.bootstrap() }
                .onAppear {
                    terminationDelegate.flush = { environment.settings.flush() }
                }
        }
        .defaultSize(width: 1280, height: 820)
        .windowResizability(.contentMinSize)

        Settings {
            SettingsView()
                .environment(environment)
        }
    }
}

/// Lives for the whole process, so a pending debounced settings write is flushed even
/// when the app quits with no window open.
@MainActor
final class TerminationDelegate: NSObject, NSApplicationDelegate {
    var flush: (() -> Void)?

    func applicationWillTerminate(_ notification: Notification) {
        flush?()
    }
}
