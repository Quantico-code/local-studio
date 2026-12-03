import Foundation

public enum AgentMessageKind: String, Codable, CaseIterable, Sendable {
    case handoff
    case reviewRequest
    case review
    case question
    case answer
    case decision
    case status
    case error

    public var title: String {
        switch self {
        case .handoff: return "Handoff"
        case .reviewRequest: return "Review requested"
        case .review: return "Review"
        case .question: return "Question"
        case .answer: return "Answer"
        case .decision: return "Decision"
        case .status: return "Status"
        case .error: return "Error"
        }
    }

    public var symbol: String {
        switch self {
        case .handoff: return "arrow.right"
        case .reviewRequest: return "checkmark.seal"
        case .review: return "text.magnifyingglass"
        case .question: return "questionmark.bubble"
        case .answer: return "bubble.left"
        case .decision: return "signpost.right"
        case .status: return "dot.radiowaves.left.and.right"
        case .error: return "exclamationmark.triangle"
        }
    }
}

public struct AgentMessage: Identifiable, Codable, Sendable, Equatable {
    public var id: UUID
    public var teamID: String
    public var fromRoleID: String
    public var toRoleID: String?
    public var jobID: UUID?
    public var kind: AgentMessageKind
    public var content: String
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        teamID: String,
        fromRoleID: String,
        toRoleID: String? = nil,
        jobID: UUID? = nil,
        kind: AgentMessageKind,
        content: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.teamID = teamID
        self.fromRoleID = fromRoleID
        self.toRoleID = toRoleID
        self.jobID = jobID
        self.kind = kind
        self.content = content
        self.createdAt = createdAt
    }
}
