import LocalStudioCore
import SwiftUI

/// The shared request phases live in core because the chat controller drives them.
/// This file only supplies the UI tint; there is no second enum to drift.
typealias MascotPhase = ChatPhase

extension ChatPhase {
    /// Only live phases use the signature palette; idle and finished states stay neutral.
    var tint: Color {
        switch self {
        case .idle, .done:
            return Brand.accent(for: .chat)
        case .engine, .load, .read, .tool:
            return Brand.cyan
        case .firstToken, .write:
            return Brand.mint
        case .think:
            return Brand.violet
        case .approval, .error:
            return Brand.magenta
        }
    }
}
