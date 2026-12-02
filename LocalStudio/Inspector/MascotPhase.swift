import LocalStudioCore
import SwiftUI

/// The phases a request moves through. M0 shows the idle row only; M1 drives the rest
/// from real events, and Pip reuses the same states in M6.
enum MascotPhase: String, CaseIterable, Sendable {
    case idle
    case engine
    case load
    case read
    case firstToken
    case think
    case write
    case tool
    case approval
    case error
    case done

    var title: String {
        switch self {
        case .idle: return "Idle"
        case .engine: return "Starting engine"
        case .load: return "Loading model"
        case .read: return "Reading prompt"
        case .firstToken: return "First token"
        case .think: return "Thinking"
        case .write: return "Writing"
        case .tool: return "Tool call"
        case .approval: return "Needs approval"
        case .error: return "Error"
        case .done: return "Done"
        }
    }

    var symbolName: String {
        switch self {
        case .idle: return "moon.zzz"
        case .engine: return "power"
        case .load: return "square.stack.3d.up"
        case .read: return "text.alignleft"
        case .firstToken: return "sparkles"
        case .think: return "brain"
        case .write: return "pencil"
        case .tool: return "wrench.and.screwdriver"
        case .approval: return "hand.raised"
        case .error: return "exclamationmark.triangle"
        case .done: return "checkmark.circle"
        }
    }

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
        case .approval:
            return Brand.magenta
        case .error:
            return Brand.magenta
        }
    }
}
