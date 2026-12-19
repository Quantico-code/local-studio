import SwiftUI

/// The signature Quanti AI palette, from quanti-ai.pagevo.uk. The gradient runs
/// mint → cyan → blue and is reserved for live things and shop calls to action.
enum Brand {
    static var mint: Color { Color(studioHex: 0x1FE8C6) }
    static var cyan: Color { Color(studioHex: 0x25C2F4) }
    static var violet: Color { Color(studioHex: 0x2F6FF6) }
    static var magenta: Color { Color(studioHex: 0x6C5CE7) }
    static var navy: Color { Color(studioHex: 0x050A26) }
    static var ink: Color { Color(studioHex: 0xEEF4FF) }
    static var muted: Color { Color(studioHex: 0x93A6D4) }
    static var deepInk: Color { Color(studioHex: 0x03102C) }

    static var gradient: LinearGradient {
        LinearGradient(
            colors: [mint, cyan, violet],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Mode accents: Chat neutral, Plan cyan, Build mint, Mission violet.
    static func accent(for mode: ChatMode) -> Color {
        switch mode {
        case .chat: return Color(studioHex: 0x9AA6B8)
        case .plan: return cyan
        case .build: return mint
        case .mission: return magenta
        }
    }
}

extension Color {
    /// Exact sRGB colour from a hex literal such as `0x1FE8C6`.
    init(studioHex hex: UInt32, opacity: Double = 1) {
        let red = Double((hex >> 16) & 0xFF) / 255
        let green = Double((hex >> 8) & 0xFF) / 255
        let blue = Double(hex & 0xFF) / 255
        self.init(.sRGB, red: red, green: green, blue: blue, opacity: opacity)
    }
}
