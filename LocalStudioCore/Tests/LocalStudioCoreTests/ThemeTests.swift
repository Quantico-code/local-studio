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

    func testNamedPalettesIgnoreTheSystem() {
        XCTAssertEqual(Theme.resolve(mode: .midnight, system: .light).appearance, .dark)
        XCTAssertEqual(Theme.resolve(mode: .ember, system: .light).appearance, .dark)
        XCTAssertEqual(Theme.resolve(mode: .terminal, system: .light).appearance, .dark)
        XCTAssertEqual(Theme.resolve(mode: .paper, system: .dark).appearance, .light)
    }

    func testEveryModeHasATitleSubtitleAndAppearance() {
        for mode in ThemeMode.allCases {
            XCTAssertFalse(mode.title.isEmpty)
            XCTAssertFalse(mode.subtitle.isEmpty)
            if mode == .system {
                XCTAssertNil(mode.colorScheme)
            } else {
                let resolved = Theme.resolve(mode: mode, system: .dark)
                XCTAssertEqual(mode.colorScheme, resolved.appearance == .dark ? .dark : .light)
            }
        }
    }

    func testNamedPalettesKeepTheRadiusOrder() {
        for theme in [Theme.midnight, Theme.ember, Theme.paper, Theme.terminal] {
            XCTAssertLessThan(theme.corners.control, theme.corners.card)
            XCTAssertLessThan(theme.corners.card, theme.corners.composer)
            XCTAssertEqual(theme.spacing.md, Theme.dark.spacing.md)
        }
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
