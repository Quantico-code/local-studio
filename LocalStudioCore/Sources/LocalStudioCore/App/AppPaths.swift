import Foundation

/// Every path the app owns, derived from one support directory so tests can use a
/// temporary root. Nothing here creates directories; call `prepare()` once at launch.
public struct AppPaths: Sendable, Equatable {
    public let supportDirectory: URL

    public init(supportDirectory: URL) {
        self.supportDirectory = supportDirectory
    }

    public static func standard(fileManager: FileManager = .default) throws -> AppPaths {
        let base = try fileManager.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        return AppPaths(supportDirectory: base.appendingPathComponent(AppIdentity.supportFolderName, isDirectory: true))
    }

    public var databaseURL: URL { supportDirectory.appendingPathComponent("db.sqlite", isDirectory: false) }
    public var settingsURL: URL { supportDirectory.appendingPathComponent("settings.json", isDirectory: false) }
    public var modelsDirectory: URL { supportDirectory.appendingPathComponent("models", isDirectory: true) }
    public var modelsIndexURL: URL { supportDirectory.appendingPathComponent("models.json", isDirectory: false) }
    public var runtimesDirectory: URL { supportDirectory.appendingPathComponent("runtimes", isDirectory: true) }
    public var mediaDirectory: URL { supportDirectory.appendingPathComponent("media", isDirectory: true) }
    public var imagesDirectory: URL { mediaDirectory.appendingPathComponent("images", isDirectory: true) }
    public var videosDirectory: URL { mediaDirectory.appendingPathComponent("videos", isDirectory: true) }
    public var meshesDirectory: URL { mediaDirectory.appendingPathComponent("3d", isDirectory: true) }
    public var kvCacheDirectory: URL { supportDirectory.appendingPathComponent("kv-cache", isDirectory: true) }
    public var logsDirectory: URL { supportDirectory.appendingPathComponent("logs", isDirectory: true) }
    public var skillsDirectory: URL { supportDirectory.appendingPathComponent("skills", isDirectory: true) }
    public var connectorsDirectory: URL { supportDirectory.appendingPathComponent("connectors", isDirectory: true) }
    public var agentsDirectory: URL { supportDirectory.appendingPathComponent("agents", isDirectory: true) }

    public var managedDirectories: [URL] {
        [
            supportDirectory,
            modelsDirectory,
            runtimesDirectory,
            mediaDirectory,
            imagesDirectory,
            videosDirectory,
            meshesDirectory,
            kvCacheDirectory,
            logsDirectory,
            skillsDirectory,
            connectorsDirectory,
            agentsDirectory
        ]
    }

    /// Creates the support tree. Idempotent; throws only on real filesystem errors.
    public func prepare(fileManager: FileManager = .default) throws {
        for directory in managedDirectories {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }
}
