import AppKit
import Foundation
import LocalStudioCore
import Observation

@MainActor
@Observable
final class DebugModel {
    struct EventLine: Identifiable, Sendable {
        let id = UUID()
        let symbol: String
        let message: String
    }

    var events: [EventLine] = []
    var counts: DatabaseCounts?
    var migrations: [String] = []
    var databaseError: String?
    var copied = false
    var memory = AppMemorySampler()
    @ObservationIgnored private var listening = false

    /// Refresh also retries a failed startup, so a transient storage error is recoverable
    /// from the diagnostic page.
    func refresh(environment: AppEnvironment) async {
        if case .failed = environment.startup {
            await environment.bootstrap()
        }
        await environment.refreshHardware()
        await loadDatabase(environment.database)
    }

    func loadDatabase(_ database: AppDatabase?) async {
        guard let database else {
            counts = nil
            migrations = []
            return
        }
        do {
            counts = try await database.counts()
            migrations = try await database.appliedMigrations()
            databaseError = nil
        } catch {
            databaseError = error.localizedDescription
        }
    }

    func listen(to bus: EventBus) async {
        if listening { return }
        listening = true
        defer { listening = false }

        let stream = await bus.stream()
        for await event in stream {
            append(event)
        }
    }

    func append(_ event: AppEvent) {
        let line = EventLine(symbol: event.symbolName, message: event.displayDescription)
        events.append(line)
        if events.count > 200 {
            events.removeFirst(events.count - 200)
        }
    }

    func copyReport(environment: AppEnvironment) {
        let snapshot = environment.snapshot
        let rows = environment.paths.managedDirectories.map { path in
            let exists = FileManager.default.fileExists(atPath: path.path)
            return "\(path.path) \(exists ? "[exists]" : "[missing]")"
        }

        let report = """
        \(AppIdentity.displayName) \(AppIdentity.versionDescription)
        \(AppIdentity.bundleIdentifier)

        Startup: \(environment.startup.summary)
        Support folder: \(environment.paths.supportDirectory.path)
        Database: \(environment.database == nil ? "not open" : "open")
        Counts: \(counts.map { "\($0.chats) chats, \($0.messages) messages, \($0.projects) projects" } ?? "not loaded")
        Migrations: \(migrations.isEmpty ? "not loaded" : migrations.joined(separator: ", "))

        Model: \(snapshot?.modelIdentifier ?? "unknown")
        Chip: \(snapshot?.chipName ?? "unknown")
        Cores: \(snapshot?.cpuCores.description ?? "unknown") CPU\(snapshot?.gpuCores.map { ", \($0) GPU" } ?? "")
        Memory: \(snapshot.map { ByteFormatting.string(bytes: $0.totalMemoryBytes) } ?? "unknown")
        Bandwidth: \(HardwareFormatting.bandwidth(snapshot?.memoryBandwidthGBps))
        Metal limit: \(HardwareFormatting.bytes(snapshot?.metalRecommendedWorkingSetBytes))
        Operating system: \(snapshot?.macOSVersion ?? "unknown")
        Apple silicon: \(snapshot.map { $0.isAppleSilicon ? "yes" : "no" } ?? "unknown")
        App memory: \(HardwareFormatting.measuredBytes(memory.footprintBytes))

        Directories:
        \(rows.joined(separator: "\n"))
        """

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(report, forType: .string)
        copied = true
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2))
            self?.copied = false
        }
    }
}
