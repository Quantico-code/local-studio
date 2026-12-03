import Foundation

/// A request's visible phase. It is driven by real engine/stream events; no timer
/// invents progress. The mascot reuses the same states.
public enum ChatPhase: String, CaseIterable, Sendable {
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

    public var title: String {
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

    public var symbolName: String {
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

    public var isLive: Bool {
        switch self {
        case .engine, .load, .read, .firstToken, .think, .write, .tool:
            return true
        case .idle, .approval, .error, .done:
            return false
        }
    }
}
