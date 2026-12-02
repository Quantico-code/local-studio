import Foundation
import GRDB

public enum MessageRole: String, Codable, Sendable, CaseIterable {
    case system
    case user
    case assistant
    case tool
}

/// One stored message. `parentID` builds branches; `sortIndex` keeps order stable when
/// timestamps collide. Metrics, tool calls and attachments are JSON so their shape can
/// evolve without a migration per field.
public struct MessageRecord: Codable, FetchableRecord, PersistableRecord, Identifiable, Sendable, Equatable {
    public static let databaseTableName = "message"

    public var id: String
    public var chatID: String
    public var parentID: String?
    public var role: MessageRole
    public var content: String
    public var reasoning: String?
    public var attachmentsJSON: String?
    public var toolCallsJSON: String?
    public var metricsJSON: String?
    public var modelID: String?
    public var createdAt: Date
    public var sortIndex: Int

    public init(
        id: String,
        chatID: String,
        parentID: String? = nil,
        role: MessageRole,
        content: String,
        reasoning: String? = nil,
        attachmentsJSON: String? = nil,
        toolCallsJSON: String? = nil,
        metricsJSON: String? = nil,
        modelID: String? = nil,
        createdAt: Date = Date(),
        sortIndex: Int
    ) {
        self.id = id
        self.chatID = chatID
        self.parentID = parentID
        self.role = role
        self.content = content
        self.reasoning = reasoning
        self.attachmentsJSON = attachmentsJSON
        self.toolCallsJSON = toolCallsJSON
        self.metricsJSON = metricsJSON
        self.modelID = modelID
        self.createdAt = createdAt
        self.sortIndex = sortIndex
    }
}
