import AppKit
import LocalStudioCore
import SwiftUI

@main
@MainActor
struct LocalStudioApp: App {
    @NSApplicationDelegateAdaptor(TerminationDelegate.self) private var terminationDelegate
    @State private var environment = AppEnvironment.live()
    /// One Forge run per process. Every window reads and ticks the same store, so two
    /// windows cannot dispatch the same asset or overwrite each other's run folder.
    @StateObject private var forge = ForgeRunStore(
        root: ForgeStorage.applicationRoot(appName: AppIdentity.supportFolderName)
    )

    var body: some Scene {
        let environment = self.environment
        WindowGroup {
            WindowShell()
                .environment(environment)
                .environmentObject(forge)
                .frame(minWidth: 900, minHeight: 600)
                .task { await environment.bootstrap() }
                .onAppear {
                    terminationDelegate.flush = { environment.settings.flush() }
                    terminationDelegate.shutdown = {
                        environment.agents.stop()
                        await environment.chat.flush()
                        await environment.agents.stopEngines()
                        await environment.engines.stop()
                    }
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
    var shutdown: (() async -> Void)?

    func applicationWillTerminate(_ notification: Notification) {
        flush?()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let shutdown else { return .terminateNow }
        Task { @MainActor in
            await shutdown()
            sender.reply(toApplicationShouldTerminate: true)
        }
        return .terminateLater
    }
}
