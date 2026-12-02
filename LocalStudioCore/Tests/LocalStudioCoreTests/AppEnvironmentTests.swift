import XCTest
@testable import LocalStudioCore

final class AppEnvironmentTests: XCTestCase {
    @MainActor
    func testBootstrapPreparesStorageScansHardwareAndOpensTheDatabase() async throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioEnvironment-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let paths = AppPaths(supportDirectory: root)
        let settings = SettingsStore(fileURL: paths.settingsURL, initial: .defaults)
        let environment = AppEnvironment(paths: paths, settings: settings)

        await environment.bootstrap()

        XCTAssertEqual(environment.startup, .ready)
        XCTAssertNotNil(environment.snapshot)
        XCTAssertTrue(FileManager.default.fileExists(atPath: paths.databaseURL.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: paths.settingsURL.path))

        let database = try XCTUnwrap(environment.database)
        let counts = try await database.counts()
        XCTAssertEqual(counts, DatabaseCounts(chats: 0, messages: 0, projects: 0))
    }

    @MainActor
    func testBootstrapIsIdempotent() async {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioEnvironment-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let paths = AppPaths(supportDirectory: root)
        let environment = AppEnvironment(
            paths: paths,
            settings: SettingsStore(fileURL: paths.settingsURL, initial: .defaults)
        )

        await environment.bootstrap()
        await environment.bootstrap()
        XCTAssertEqual(environment.startup, .ready)
    }
}
