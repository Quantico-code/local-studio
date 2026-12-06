import SwiftUI

public extension Theme {
    /// The slow backdrop a palette can draw behind chat content. A theme that does
    /// not name one uses `.none` and paints only its `background`; the app never
    /// decides that a palette should animate by its name.
    /// `Color` is an immutable value and Sendable in the macOS 14 SDK; the
    /// unchecked conformance keeps older SDKs (where Color predates Sendable)
    /// warning-free, the same way `Theme` itself is declared.
    struct Ambient: @unchecked Sendable, Equatable {
        public enum Kind: String, Sendable, CaseIterable, Hashable {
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

        public let kind: Kind
        /// Particles, pulses and sparkles.
        public let tint: Color
        /// The wide wash behind them.
        public let glow: Color
        /// 0...1: particle count and opacity. The renderer clamps it.
        public let intensity: Double
        /// Multiplier on the designed drift speed; 1 is the intended pace.
        public let speed: Double

        public init(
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

        public static let none = Ambient(kind: .none)

        public var isAnimated: Bool { kind != .none }
    }
}
