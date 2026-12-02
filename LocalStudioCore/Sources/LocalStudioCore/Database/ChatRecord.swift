import Foundation
import GRDB

/// One chat. A chat can change model or engine midway; each message stores the model
/// that produced it, so this row only carries the current defaults.
public struct ChatRecord: Codable, FetchableRecord, PersistableRecord, Identifiable, Sendable, Equatable {
    public static let databaseTableName = "chat"

    public var id: String
    public var title: String
    public var createdAt: Date
    public var updatedAt: Date
    public var pinned: Bool
    public var projectID: String?
    public var archived: Bool
    public var modelID: String?
    public var engineID: String?
    public var variant: String?
    public var mode: ChatMode
    public var settingsSnapshotJSON: String?
    public var skillIDsJSON: String?
    public var connectorIDsJSON: String?
    public var kvCacheHandle: String?
    public var lastKnownContextSize: Int?

    public init(
        id: String,
        title: String,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        pinned: Bool = false,
        projectID: String? = nil,
        archived: Bool = false,
        modelID: String? = nil,
        engineID: String? = nil,
        variant: String? = nil,
        mode: ChatMode = .chat,
        settingsSnapshotJSON: String? = nil,
        skillIDsJSON: String? = nil,
        connectorIDsJSON: String? = nil,
        kvCacheHandle: String? = nil,
        lastKnownContextSize: Int? = nil
    ) {
        self.id = id
        self.title = title
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.pinned = pinned
        self.projectID = projectID
        self.archived = archived
        self.modelID = modelID
        self.engineID = engineID
        self.variant = variant
        self.mode = mode
        self.settingsSnapshotJSON = settingsSnapshotJSON
        self.skillIDsJSON = skillIDsJSON
        self.connectorIDsJSON = connectorIDsJSON
        self.kvCacheHandle = kvCacheHandle
        self.lastKnownContextSize = lastKnownContextSize
    }
}
