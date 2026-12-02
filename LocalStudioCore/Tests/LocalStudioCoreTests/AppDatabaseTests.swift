import XCTest
@testable import LocalStudioCore

final class AppDatabaseTests: XCTestCase {
    func testMigrationCreatesV1() async throws {
        let database = try AppDatabase(location: .memory)
        let migrations = try await database.appliedMigrations()
        XCTAssertEqual(migrations, ["v1_initial"])

        let counts = try await database.counts()
        XCTAssertEqual(counts, DatabaseCounts(chats: 0, messages: 0, projects: 0))
    }

    func testChatAndMessagesRoundTripInOrder() async throws {
        let database = try AppDatabase(location: .memory)
        try await database.saveProject(ProjectRecord(id: "p1", name: "Project"))

        let chat = ChatRecord(id: "c1", title: "Hello", mode: .build)
        try await database.saveChat(chat)

        try await database.appendMessage(
            MessageRecord(id: "m2", chatID: "c1", role: .assistant, content: "Hi", sortIndex: 1)
        )
        try await database.appendMessage(
            MessageRecord(id: "m1", chatID: "c1", role: .user, content: "Hello", sortIndex: 0)
        )

        let messages = try await database.fetchMessages(chatID: "c1")
        XCTAssertEqual(messages.map(\.id), ["m1", "m2"])
        XCTAssertEqual(messages.first?.role, .user)

        let loaded = try await database.fetchChat(id: "c1")
        XCTAssertEqual(loaded?.mode, .build)
        XCTAssertEqual(loaded?.title, "Hello")

        let projects = try await database.fetchProjects()
        XCTAssertEqual(projects.count, 1)
    }

    func testDeletingAChatCascadesToItsMessages() async throws {
        let database = try AppDatabase(location: .memory)
        try await database.saveChat(ChatRecord(id: "c1", title: "Doomed"))
        try await database.appendMessage(
            MessageRecord(id: "m1", chatID: "c1", role: .user, content: "x", sortIndex: 0)
        )

        let deleted = try await database.deleteChat(id: "c1")
        XCTAssertTrue(deleted)

        let messages = try await database.fetchMessages(chatID: "c1")
        XCTAssertTrue(messages.isEmpty)
    }

    func testArchivedChatsAreHiddenByDefault() async throws {
        let database = try AppDatabase(location: .memory)
        try await database.saveChat(ChatRecord(id: "visible", title: "Visible"))
        try await database.saveChat(ChatRecord(id: "archived", title: "Archived", archived: true))

        let visible = try await database.fetchChats()
        XCTAssertEqual(visible.map(\.id), ["visible"])

        let all = try await database.fetchChats(includeArchived: true)
        XCTAssertEqual(Set(all.map(\.id)), ["visible", "archived"])
    }
}
