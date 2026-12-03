import LocalStudioCore
import SwiftUI

extension AgentRoleColor {
    var color: Color {
        switch self {
        case .mint: return Brand.mint
        case .cyan: return Brand.cyan
        case .violet: return Brand.violet
        case .magenta: return Brand.magenta
        case .amber: return Color(studioHex: 0xF5B84C)
        case .blue: return Color(studioHex: 0x5B9CF6)
        case .green: return Color(studioHex: 0x64C97A)
        case .slate: return Color(studioHex: 0x9AA6B8)
        }
    }
}
