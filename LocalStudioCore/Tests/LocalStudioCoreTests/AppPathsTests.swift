import XCTest
@testable import LocalStudioCore

final class AppPathsTests: XCTestCase {
    func testPrepareCreatesEveryManagedDirectory() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioPaths-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let paths = AppPaths(supportDirectory: root)
        try paths.prepare()

        for directory in paths.managedDirectories {
            var isDirectory: ObjCBool = false
            XCTAssertTrue(
                FileManager.default.fileExists(atPath: directory.path, isDirectory: &isDirectory),
                "missing \(directory.path)"
            )
            XCTAssertTrue(isDirectory.boolValue)
        }
    }

    func testPathsAreInsideTheSupportDirectory() {
        let root = URL(fileURLWithPath: "/tmp/LocalStudio-test", isDirectory: true)
        let paths = AppPaths(supportDirectory: root)

        XCTAssertEqual(paths.databaseURL.deletingLastPathComponent().standardizedFileURL.path, root.standardizedFileURL.path)
        XCTAssertEqual(paths.settingsURL.deletingLastPathComponent().standardizedFileURL.path, root.standardizedFileURL.path)
        XCTAssertEqual(paths.imagesDirectory.deletingLastPathComponent().standardizedFileURL.path, paths.mediaDirectory.standardizedFileURL.path)
        XCTAssertEqual(paths.meshesDirectory.deletingLastPathComponent().standardizedFileURL.path, paths.mediaDirectory.standardizedFileURL.path)
    }

    func testPrepareIsIdempotent() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("LocalStudioPaths-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let paths = AppPaths(supportDirectory: root)
        try paths.prepare()
        try paths.prepare()
        XCTAssertTrue(FileManager.default.fileExists(atPath: paths.dbDirectoryForTest))
    }
}

private extension AppPaths {
    var dbDirectoryForTest: String {
        databaseURL.deletingLastPathComponent().path
    }
}
