import Foundation

public struct ChatMessage: Identifiable, Sendable, Equatable {
    public enum Role: String, Codable, Sendable {
        case system
        case user
        case assistant
    }

    public var id: UUID
    public var role: Role
    public var content: String
    public var reasoning: String
    public var isStreaming: Bool
    public var createdAt: Date
    public var usage: ChatUsage?

    public init(
        id: UUID = UUID(),
        role: Role,
        content: String = "",
        reasoning: String = "",
        isStreaming: Bool = false,
        createdAt: Date = Date(),
        usage: ChatUsage? = nil
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.reasoning = reasoning
        self.isStreaming = isStreaming
        self.createdAt = createdAt
        self.usage = usage
    }
}
