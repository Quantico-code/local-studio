import SwiftUI
import XCTest
@testable import LocalStudioCore

final class ThemeTests: XCTestCase {
    func testExplicitModesIgnoreTheSystem() {
        XCTAssertEqual(Theme.resolve(mode: .dark, system: .light).appearance, .dark)
        XCTAssertEqual(Theme.resolve(mode: .light, system: .dark).appearance, .light)
    }

    func testSystemModeFollowsTheSystem() {
        XCTAssertEqual(Theme.resolve(mode: .system, system: .dark).appearance, .dark)
        XCTAssertEqual(Theme.resolve(mode: .system, system: .light).appearance, .light)
    }

    func testTokensAreOrderedAndConsistent() {
        XCTAssertEqual(Theme.dark.corners.composer, 22)
        XCTAssertLessThan(Theme.light.corners.control, Theme.light.corners.card)
        XCTAssertLessThan(Theme.dark.corners.card, Theme.dark.corners.composer)
        XCTAssertEqual(Theme.dark.spacing.md, 16)
        XCTAssertEqual(Theme.dark.spacing.xxs, 4)
        XCTAssertTrue(Theme.dark.isDark)
        XCTAssertFalse(Theme.light.isDark)
    }
}
