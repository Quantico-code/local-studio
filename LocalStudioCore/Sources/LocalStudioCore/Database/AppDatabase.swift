import Foundation
import GRDB

public enum AppDatabaseError: Error, Sendable {
    case storageUnavailable
}

public struct DatabaseCounts: Sendable, Equatable {
    public let chats: Int
    public let messages: Int
    public let projects: Int

    public init(chats: Int, messages: Int, projects: Int) {
        self.chats = chats
        self.messages = messages
        self.projects = projects
    }
}

/// All persistent conversation data. The on-disk store uses `DatabasePool` (WAL);
/// tests use an in-memory `DatabaseQueue` with the same migrations.
public actor AppDatabase {
    public enum Location: Sendable, Equatable {
        case file(URL)
        case memory
    }

    private let pool: DatabasePool?
    private let queue: DatabaseQueue?

    public init(location: Location) throws {
        var configuration = Configuration()
        configuration.foreignKeysEnabled = true
        let migrator = Migrations.makeMigrator()

        switch location {
        case .file(let url):
            let pool = try DatabasePool(path: url.path, configuration: configuration)
            try migrator.migrate(pool)
            self.pool = pool
            self.queue = nil
        case .memory:
            let queue = try DatabaseQueue(configuration: configuration)
            try migrator.migrate(queue)
            self.pool = nil
            self.queue = queue
        }
    }

    // MARK: - Schema

    public func appliedMigrations() async throws -> [String] {
        try await read { db in
            try String.fetchAll(db, sql: "SELECT identifier FROM grdb_migrations ORDER BY identifier")
        }
    }

    public func counts() async throws -> DatabaseCounts {
        try await read { db in
            DatabaseCounts(
                chats: try ChatRecord.fetchCount(db),
                messages: try MessageRecord.fetchCount(db),
                projects: try ProjectRecord.fetchCount(db)
            )
        }
    }

    // MARK: - Projects

    public func saveProject(_ project: ProjectRecord) async throws {
        try await write { db in
            try project.save(db)
        }
    }

    public func fetchProjects() async throws -> [ProjectRecord] {
        try await read { db in
            try ProjectRecord.order(Column("updatedAt").desc).fetchAll(db)
        }
    }

    public func deleteProject(id: String) async throws -> Bool {
        try await write { db in
            try ProjectRecord.deleteOne(db, key: id)
        }
    }

    // MARK: - Chats

    public func saveChat(_ chat: ChatRecord) async throws {
        try await write { db in
            try chat.save(db)
        }
    }

    public func fetchChat(id: String) async throws -> ChatRecord? {
        try await read { db in
            try ChatRecord.fetchOne(db, key: id)
        }
    }

    public func fetchChats(
        includeArchived: Bool = false,
        search: String = "",
        limit: Int? = nil
    ) async throws -> [ChatRecord] {
        try await read { db in
            var request = ChatRecord.order(Column("pinned").desc, Column("updatedAt").desc)
            if !includeArchived {
                request = request.filter(Column("archived") == false)
            }
            let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
            if !query.isEmpty {
                let escaped = query
                    .replacingOccurrences(of: "\\", with: "\\\\")
                    .replacingOccurrences(of: "%", with: "\\%")
                    .replacingOccurrences(of: "_", with: "\\_")
                let pattern = "%\(escaped)%"
                request = request.filter(
                    sql: "(title LIKE ? ESCAPE '\\' OR id IN (SELECT chatID FROM message WHERE content LIKE ? ESCAPE '\\'))",
                    arguments: [pattern, pattern]
                )
            }
            if let limit {
                request = request.limit(max(1, limit))
            }
            return try request.fetchAll(db)
        }
    }

    public func touchChat(id: String, modelID: String?) async throws {
        try await write { db in
            try db.execute(
                sql: "UPDATE chat SET updatedAt = ?, modelID = COALESCE(?, modelID) WHERE id = ?",
                arguments: [Date(), modelID, id]
            )
        }
    }

    public func deleteChat(id: String) async throws -> Bool {
        try await write { db in
            try ChatRecord.deleteOne(db, key: id)
        }
    }

    // MARK: - Messages

    public func appendMessage(_ message: MessageRecord) async throws {
        try await write { db in
            try message.insert(db)
        }
    }

    /// Appends a message at the end of its chat and assigns its `sortIndex` inside the
    /// same write, so two concurrent appends cannot pick the same index.
    public func appendMessageAtEnd(_ message: MessageRecord) async throws {
        try await write { db in
            var record = message
            let next = try Int.fetchOne(
                db,
                sql: "SELECT MAX(sortIndex) + 1 FROM message WHERE chatID = ?",
                arguments: [message.chatID]
            )
            record.sortIndex = next ?? 0
            try record.insert(db)
        }
    }

    public func updateMessage(
        id: String,
        content: String,
        reasoning: String?,
        metricsJSON: String?
    ) async throws {
        try await write { db in
            try db.execute(
                sql: "UPDATE message SET content = ?, reasoning = ?, metricsJSON = ? WHERE id = ?",
                arguments: [content, reasoning, metricsJSON, id]
            )
        }
    }

    public func deleteMessage(id: String) async throws {
        try await write { db in
            try db.execute(sql: "DELETE FROM message WHERE id = ?", arguments: [id])
        }
    }

    public func fetchMessages(chatID: String) async throws -> [MessageRecord] {
        try await read { db in
            try MessageRecord
                .filter(Column("chatID") == chatID)
                .order(Column("sortIndex"))
                .fetchAll(db)
        }
    }

    // MARK: - Storage helpers

    private func read<T: Sendable>(_ body: @escaping @Sendable (Database) throws -> T) async throws -> T {
        if let pool {
            return try await pool.read(body)
        }
        if let queue {
            return try await queue.read(body)
        }
        throw AppDatabaseError.storageUnavailable
    }

    private func write<T: Sendable>(_ body: @escaping @Sendable (Database) throws -> T) async throws -> T {
        if let pool {
            return try await pool.write(body)
        }
        if let queue {
            return try await queue.write(body)
        }
        throw AppDatabaseError.storageUnavailable
    }
}
