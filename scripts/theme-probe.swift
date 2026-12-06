import Foundation

/// The design-layer invariants that `ThemeTests` asserts, run as a small
/// executable so they can execute on a host without the Swift 6 toolchain the
/// package needs. `scripts/verify.sh` compiles this against the real core
/// design sources, so a palette added without a character fails the checks
/// instead of shipping a red test suite.
///
/// Top-level code needs a file named `main.swift`, so this uses `@main`.
@main
struct ThemeProbe {
    static func main() {
        var failures: [String] = []
        let modes = ThemeMode.allCases
        if modes.count != 17 {
            failures.append("expected 17 modes, found \(modes.count)")
        }

        var animated = 0
        for mode in modes {
            let theme = Theme.resolve(mode: mode, system: .dark)
            guard mode.isAnimated else {
                if theme.character != .plain {
                    failures.append("\(mode.rawValue): still palette carries a character")
                }
                continue
            }
            animated += 1
            if theme.character.chrome == .plain {
                failures.append("\(mode.rawValue): plain chrome")
            }
            if theme.character.energy <= 0 {
                failures.append("\(mode.rawValue): zero energy")
            }
            if theme.character.tempo <= 0 {
                failures.append("\(mode.rawValue): zero tempo")
            }
            if theme.chromeBorder == theme.hairline {
                failures.append("\(mode.rawValue): border is still a hairline")
            }
            if theme.chromeGlow == .clear {
                failures.append("\(mode.rawValue): glow is clear")
            }
            if theme.ambient.kind == .none {
                failures.append("\(mode.rawValue): no ambient kind")
            }
        }
        if animated != 10 {
            failures.append("expected 10 animated modes, found \(animated)")
        }
        if !Theme.resolve(mode: .inferno, system: .light).isDark {
            failures.append("inferno: a light system must still resolve dark")
        }

        for failure in failures {
            print("FAIL \(failure)")
        }
        print("theme probe: \(modes.count) modes, \(animated) lit palettes carry a character")
        if !failures.isEmpty {
            exit(1)
        }
    }
}
