import SwiftUI

extension Theme {
    /// The slow backdrop a palette can draw behind chat content. A theme that does
    /// not name one uses `.none` and paints only its `background`; the app never
    /// decides that a palette should animate by its name.
    struct Ambient: Equatable {
        enum Kind: String, CaseIterable, Hashable {
            case none
            case embers
            case snow
            case circuit
            case arcana
            case aurora
            case nebula
            case petals
            case rain
            case bubbles
            case neon
        }

        let kind: Kind
        /// Particles, pulses and sparkles.
        let tint: Color
        /// The wide wash behind them.
        let glow: Color
        /// 0...1: particle count and opacity. The renderer clamps it.
        let intensity: Double
        /// Multiplier on the designed drift speed; 1 is the intended pace.
        let speed: Double

        init(
            kind: Kind,
            tint: Color = .clear,
            glow: Color = .clear,
            intensity: Double = 1,
            speed: Double = 1
        ) {
            self.kind = kind
            self.tint = tint
            self.glow = glow
            self.intensity = intensity
            self.speed = speed
        }

        static let none = Ambient(kind: .none)

        var isAnimated: Bool { kind != .none }
    }
}
