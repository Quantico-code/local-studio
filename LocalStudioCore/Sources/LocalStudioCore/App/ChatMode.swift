import Foundation

/// The four composer modes. Data-only here; prompts and tool policies land in M7.
public enum ChatMode: String, Codable, Sendable, CaseIterable, Identifiable {
    case chat
    case plan
    case build
    case mission

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .chat: return "Chat"
        case .plan: return "Plan"
        case .build: return "Build"
        case .mission: return "Mission"
        }
    }

    public var placeholder: String {
        switch self {
        case .chat: return "Ask anything"
        case .plan: return "Plan anything"
        case .build: return "Build something"
        case .mission: return "Give it a mission"
        }
    }

    public var systemImage: String {
        switch self {
        case .chat: return "bubble.left"
        case .plan: return "list.bullet.rectangle"
        case .build: return "hammer"
        case .mission: return "flag.checkered"
        }
    }
}
