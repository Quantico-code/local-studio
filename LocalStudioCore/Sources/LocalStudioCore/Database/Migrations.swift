import Foundation
import GRDB

enum Migrations {
    static func makeMigrator() -> DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.registerMigration("v1_initial") { db in
            try db.create(table: "project") { table in
                table.primaryKey("id", .text)
                table.column("name", .text).notNull()
                table.column("instructions", .text)
                table.column("defaultModelID", .text)
                table.column("defaultMode", .text)
                table.column("createdAt", .datetime).notNull()
                table.column("updatedAt", .datetime).notNull()
            }

            try db.create(table: "chat") { table in
                table.primaryKey("id", .text)
                table.column("title", .text).notNull()
                table.column("createdAt", .datetime).notNull()
                table.column("updatedAt", .datetime).notNull()
                table.column("pinned", .boolean).notNull().defaults(to: false)
                table.column("projectID", .text).references("project", onDelete: .setNull)
                table.column("archived", .boolean).notNull().defaults(to: false)
                table.column("modelID", .text)
                table.column("engineID", .text)
                table.column("variant", .text)
                table.column("mode", .text).notNull().defaults(to: ChatMode.chat.rawValue)
                table.column("settingsSnapshotJSON", .text)
                table.column("skillIDsJSON", .text)
                table.column("connectorIDsJSON", .text)
                table.column("kvCacheHandle", .text)
                table.column("lastKnownContextSize", .integer)
            }

            try db.create(index: "chat_on_updatedAt", on: "chat", columns: ["updatedAt"])
            try db.create(index: "chat_on_projectID", on: "chat", columns: ["projectID"])

            try db.create(table: "message") { table in
                table.primaryKey("id", .text)
                table.column("chatID", .text).notNull().references("chat", onDelete: .cascade)
                table.column("parentID", .text).references("message", onDelete: .setNull)
                table.column("role", .text).notNull()
                table.column("content", .text).notNull().defaults(to: "")
                table.column("reasoning", .text)
                table.column("attachmentsJSON", .text)
                table.column("toolCallsJSON", .text)
                table.column("metricsJSON", .text)
                table.column("modelID", .text)
                table.column("createdAt", .datetime).notNull()
                table.column("sortIndex", .integer).notNull()
            }

            try db.create(index: "message_on_chat_sort", on: "message", columns: ["chatID", "sortIndex"])
        }

        return migrator
    }
}
