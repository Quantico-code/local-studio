import Foundation
import GRDB

/// A folder of chats with its own instructions, default model and default mode.
/// Knowledge collection IDs attach in M11.
public struct ProjectRecord: Codable, FetchableRecord, PersistableRecord, Identifiable, Sendable, Equatable {
    public static let databaseTableName = "project"

    public var id: String
    public var name: String
    public var instructions: String?
    public var defaultModelID: String?
    public var defaultMode: ChatMode?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: String,
        name: String,
        instructions: String? = nil,
        defaultModelID: String? = nil,
        defaultMode: ChatMode? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.instructions = instructions
        self.defaultModelID = defaultModelID
        self.defaultMode = defaultMode
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
