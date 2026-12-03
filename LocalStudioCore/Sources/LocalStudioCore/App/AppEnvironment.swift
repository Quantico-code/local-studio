import Foundation
import Observation

/// Composition root for the app target. Owns the long-lived services and the startup
/// state, so the shell can show an honest status instead of failing silently.
@MainActor
@Observable
public final class AppEnvironment {
    public enum Startup: Sendable, Equatable {
        case idle
        case preparing
        case ready
        case failed(String)

        public var summary: String {
            switch self {
            case .idle: return "Idle"
            case .preparing: return "Preparing"
            case .ready: return "Ready"
            case .failed(let message): return "Failed — \(message)"
            }
        }
    }

    public let paths: AppPaths
    public let settings: SettingsStore
    public let events: EventBus
    public let hardware: HardwareProfiler
    public let appMemory = AppMemorySampler()
    public let catalog: ModelCatalog
    public let library: ModelLibrary
    public let engines: EngineManager
    public let generation: GenerationService
    public let chat: ChatController
    public let agents: AgentStudio

    public private(set) var snapshot: HardwareSnapshot?
    public private(set) var database: AppDatabase?
    public private(set) var startup: Startup = .idle
    public private(set) var pathWarning: String?
    public private(set) var catalogError: String?

    public init(
        paths: AppPaths,
        settings: SettingsStore,
        events: EventBus = EventBus(),
        hardware: HardwareProfiler = HardwareProfiler(),
        catalog: ModelCatalog = .empty
    ) {
        self.paths = paths
        self.settings = settings
        self.events = events
        self.hardware = hardware
        self.catalog = catalog

        let generation = GenerationService(events: events)
        let library = ModelLibrary(
            modelsDirectory: paths.modelsDirectory,
            indexURL: paths.modelsIndexURL
        )
        let engines = EngineManager(
            events: events,
            runtimeDirectory: paths.runtimesDirectory,
            logDirectory: paths.logsDirectory
        )
        self.generation = generation
        self.library = library
        self.engines = engines
        self.chat = ChatController(engines: engines, generation: generation, library: library)
        self.agents = AgentStudio(paths: paths, engines: engines, library: library)
        self.chat.onChatOpened = { [settings] id in
            settings.values.general.lastOpenedChatID = id
        }
    }

    /// Builds the live environment. Under XCTest it deliberately uses a temporary
    /// support folder so a test run can never create or mutate the user's real store.
    /// If Application Support cannot be resolved the app still launches with a
    /// temporary store and an explicit warning.
    public static func live() -> AppEnvironment {
        var warning: String?
        let paths: AppPaths

        if isRunningTests {
            let testRoot = FileManager.default.temporaryDirectory
                .appendingPathComponent("LocalStudioTests-\(ProcessInfo.processInfo.processIdentifier)", isDirectory: true)
            paths = AppPaths(supportDirectory: testRoot)
            warning = "Running under XCTest: using a temporary support folder."
        } else {
            do {
                paths = try AppPaths.standard()
            } catch {
                warning = "Application Support is unavailable: \(error.localizedDescription)"
                let fallback = FileManager.default.temporaryDirectory
                    .appendingPathComponent("LocalStudioSupport", isDirectory: true)
                paths = AppPaths(supportDirectory: fallback)
            }
        }

        let settings = SettingsStore(fileURL: paths.settingsURL)

        let catalog: ModelCatalog
        var catalogWarning: String?
        do {
            catalog = try ModelCatalog.loadBundled()
        } catch {
            catalog = .empty
            catalogWarning = "The bundled model catalog could not be read: \(error.localizedDescription)"
        }

        let environment = AppEnvironment(paths: paths, settings: settings, catalog: catalog)
        environment.pathWarning = warning
        environment.catalogError = catalogWarning
        return environment
    }

    /// Scans hardware first (it cannot fail), then opens storage in its own step.
    /// A storage failure therefore never hides the Mac's specs, and calling this again
    /// after a failure retries both steps.
    public func bootstrap() async {
        switch startup {
        case .preparing, .ready:
            return
        case .idle, .failed:
            break
        }

        startup = .preparing

        let scanned = await hardware.scan()
        snapshot = scanned
        await events.publish(.hardwareScanned(scanned))

        do {
            try paths.prepare()
            settings.saveNow()
            library.load()
            chat.ensureSelection()
            agents.load()
            let databaseURL = paths.databaseURL
            let openedDatabase = try await Task.detached(priority: .utility) {
                try AppDatabase(location: .file(databaseURL))
            }.value
            database = openedDatabase
            await chat.attachHistory(openedDatabase)
            if chat.messages.isEmpty {
                let lastID = settings.values.general.lastOpenedChatID
                if let lastID {
                    await chat.openChat(id: lastID)
                }
                if chat.currentChatID == nil, let latest = chat.history.recentChats.first {
                    await chat.openChat(id: latest.id)
                }
            }
            await engines.detect()
            startup = .ready
        } catch {
            startup = .failed(error.localizedDescription)
            await events.publish(
                .error(AppErrorEvent(domain: "startup", message: error.localizedDescription, isRecoverable: true))
            )
        }
    }

    public func refreshHardware() async {
        let scanned = await hardware.scan()
        snapshot = scanned
        await events.publish(.hardwareScanned(scanned))
    }

    private static var isRunningTests: Bool {
        let environment = ProcessInfo.processInfo.environment
        return environment["XCTestConfigurationFilePath"] != nil
            || environment["XCTestBundlePath"] != nil
    }
}
