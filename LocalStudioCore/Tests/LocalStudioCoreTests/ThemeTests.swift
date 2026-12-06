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
        let darkModes: [ThemeMode] = [
            .midnight, .ember, .terminal, .inferno, .glacier, .circuit, .arcana, .aurora,
            .nebula, .sakura, .tempest, .abyss, .neon
        ]
        for mode in darkModes {
            XCTAssertEqual(Theme.resolve(mode: mode, system: .light).appearance, .dark, mode.title)
        }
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
        let themes: [Theme] = [
            .midnight, .ember, .paper, .terminal,
            .inferno, .glacier, .circuit, .arcana, .aurora,
            .nebula, .sakura, .tempest, .abyss, .neon
        ]
        for theme in themes {
            XCTAssertLessThan(theme.corners.control, theme.corners.card)
            XCTAssertLessThan(theme.corners.card, theme.corners.composer)
            XCTAssertEqual(theme.spacing.md, Theme.dark.spacing.md)
        }
    }

    func testAnimatedThemesCarryABackdrop() {
        XCTAssertEqual(
            ThemeMode.allCases.filter(\.isAnimated).map(\.title),
            ["Inferno", "Glacier", "Circuit", "Arcana", "Aurora", "Nebula", "Sakura", "Tempest", "Abyss", "Neon"]
        )
        for mode in ThemeMode.allCases where mode.isAnimated {
            let ambient = Theme.resolve(mode: mode, system: .dark).ambient
            XCTAssertTrue(ambient.isAnimated)
            XCTAssertNotEqual(ambient.kind, .none)
            XCTAssertGreaterThan(ambient.intensity, 0)
            XCTAssertGreaterThan(ambient.speed, 0)
        }
    }

    func testStillThemesHaveNoBackdrop() {
        for mode in ThemeMode.allCases where !mode.isAnimated {
            XCTAssertEqual(Theme.resolve(mode: mode, system: .dark).ambient, Theme.Ambient.none)
        }
    }

    func testAnimatedThemesCoverEveryBackdropKind() {
        let kinds = Set(
            ThemeMode.allCases
                .filter(\.isAnimated)
                .map { Theme.resolve(mode: $0, system: .dark).ambient.kind }
        )
        XCTAssertEqual(
            kinds,
            Set([.embers, .snow, .circuit, .arcana, .aurora, .nebula, .petals, .rain, .bubbles, .neon])
        )
    }

    func testRawValuesStayStableForTheSettingsFile() {
        // These strings are on-disk keys; renaming one would silently reset a
        // user's choice through the section fallback.
        XCTAssertEqual(
            ThemeMode.allCases.map(\.rawValue),
            [
                "system", "light", "dark", "midnight", "ember", "paper", "terminal",
                "inferno", "glacier", "circuit", "arcana", "aurora",
                "nebula", "sakura", "tempest", "abyss", "neon"
            ]
        )
    }

    func testLitPalettesCarryAMotionCharacter() {
        for mode in ThemeMode.allCases where mode.isAnimated {
            let theme = Theme.resolve(mode: mode, system: .dark)
            XCTAssertNotEqual(theme.character.chrome, .plain, mode.title)
            XCTAssertGreaterThan(theme.character.energy, 0, mode.title)
            XCTAssertGreaterThan(theme.character.tempo, 0, mode.title)
        }
        for mode in ThemeMode.allCases where !mode.isAnimated {
            XCTAssertEqual(Theme.resolve(mode: mode, system: .dark).character, .plain, mode.title)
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
