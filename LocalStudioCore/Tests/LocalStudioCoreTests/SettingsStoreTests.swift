import XCTest
@testable import LocalStudioCore

final class SettingsStoreTests: XCTestCase {
    @MainActor
    func testRoundTripThroughDisk() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("settings.json")

        let store = SettingsStore(fileURL: url, initial: .defaults)
        store.values.appearance.theme = .light
        store.values.general.idleUnloadMinutes = 30
        store.saveNow()

        XCTAssertNil(store.lastError)
        XCTAssertTrue(FileManager.default.fileExists(atPath: url.path))

        let reloaded = SettingsStore(fileURL: url)
        XCTAssertEqual(reloaded.values.appearance.theme, .light)
        XCTAssertEqual(reloaded.values.general.idleUnloadMinutes, 30)
    }

    @MainActor
    func testCorruptFileFallsBackToDefaults() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("settings.json")
        try Data("not json at all".utf8).write(to: url)

        let store = SettingsStore(fileURL: url)
        XCTAssertEqual(store.values, .defaults)
    }

    @MainActor
    func testIncompleteSectionResetsOnlyThatSection() throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("settings.json")
        let json = """
        {
          "schemaVersion": 1,
          "appearance": { "theme": "not-a-theme" },
          "general": { "defaultMode": "plan", "idleUnloadMinutes": 5, "sendKey": "returnKey" }
        }
        """
        try Data(json.utf8).write(to: url)

        let store = SettingsStore(fileURL: url)
        XCTAssertEqual(store.values.appearance, .defaults)
        XCTAssertEqual(store.values.general.defaultMode, .plan)
        XCTAssertEqual(store.values.general.idleUnloadMinutes, 5)
    }

    @MainActor
    func testResetToDefaults() {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioSettings-\(UUID().uuidString).json")
        let store = SettingsStore(fileURL: url, initial: .defaults)
        store.values.general.idleUnloadMinutes = 0
        store.resetToDefaults()
        XCTAssertEqual(store.values, .defaults)
    }

    private func makeTemporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
}
