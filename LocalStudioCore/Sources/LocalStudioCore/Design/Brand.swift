import SwiftUI

/// The signature palette. The gradient is reserved for live things (streaming,
/// reasoning and quant dials, the mascot, focus rings) and used sparingly.
public enum Brand {
    public static var mint: Color { Color(studioHex: 0x3DDC97) }
    public static var cyan: Color { Color(studioHex: 0x2EC4F1) }
    public static var violet: Color { Color(studioHex: 0x8B5CF6) }
    public static var magenta: Color { Color(studioHex: 0xEC4899) }

    public static var gradient: LinearGradient {
        LinearGradient(
            colors: [mint, cyan, violet, magenta],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Mode accents: Chat neutral, Plan cyan, Build mint, Mission magenta.
    public static func accent(for mode: ChatMode) -> Color {
        switch mode {
        case .chat: return Color(studioHex: 0x9AA6B8)
        case .plan: return cyan
        case .build: return mint
        case .mission: return magenta
        }
    }
}

extension Color {
    /// Exact sRGB colour from a hex literal such as `0x3DDC97`.
    public init(studioHex hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
