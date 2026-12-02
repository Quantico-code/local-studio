import Foundation
import Observation
import os

/// Observable settings owner. Writes the whole document atomically after a short
/// debounce, so dragging a slider does not hammer the disk. Failures are surfaced in
/// `lastError` instead of being swallowed.
@MainActor
@Observable
public final class SettingsStore {
    public private(set) var fileURL: URL
    public var values: AppSettings {
        didSet {
            if values != oldValue {
                scheduleSave()
            }
        }
    }
    public private(set) var lastError: String?

    @ObservationIgnored private var saveTask: Task<Void, Never>?
    private let logger = Logger(subsystem: AppIdentity.bundleIdentifier, category: "settings")

    public init(fileURL: URL, initial: AppSettings? = nil) {
        self.fileURL = fileURL
        self.values = initial ?? Self.load(from: fileURL)
    }

    public static func load(from url: URL) -> AppSettings {
        guard let data = try? Data(contentsOf: url) else {
            return .defaults
        }
        do {
            return try JSONDecoder.studio.decode(AppSettings.self, from: data)
        } catch {
            Logger(subsystem: AppIdentity.bundleIdentifier, category: "settings")
                .error("Settings file unreadable, using defaults: \(error.localizedDescription, privacy: .public)")
            return .defaults
        }
    }

    /// Writes immediately and cancels any pending debounce. Safe to call repeatedly.
    public func saveNow() {
        saveTask?.cancel()
        saveTask = nil
        do {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder.studio.encode(values)
            try data.write(to: fileURL, options: .atomic)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
            logger.error("Failed to save settings: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Persist any debounced change now. Called on quit and by tests.
    public func flush() {
        saveNow()
    }

    public func resetToDefaults() {
        values = .defaults
    }

    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }
}
