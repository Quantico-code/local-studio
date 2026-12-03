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

    func testMessageUpdateSortingAndDeletion() async throws {
        let database = try AppDatabase(location: .memory)
        try await database.saveChat(ChatRecord(id: "c1", title: "History"))

        try await database.appendMessageAtEnd(
            MessageRecord(id: "m1", chatID: "c1", role: .assistant, content: "partial", sortIndex: 0)
        )
        try await database.appendMessageAtEnd(
            MessageRecord(id: "m2", chatID: "c1", role: .user, content: "next", sortIndex: 0)
        )
        let appended = try await database.fetchMessages(chatID: "c1")
        XCTAssertEqual(appended.map(\.id), ["m1", "m2"])
        XCTAssertEqual(appended.map(\.sortIndex), [0, 1])

        try await database.updateMessage(
            id: "m1",
            content: "finished",
            reasoning: "because",
            metricsJSON: "{\"completionTokens\":2}"
        )
        let messages = try await database.fetchMessages(chatID: "c1")
        XCTAssertEqual(messages.first?.content, "finished")
        XCTAssertEqual(messages.first?.reasoning, "because")
        XCTAssertEqual(messages.first?.metricsJSON, "{\"completionTokens\":2}")

        try await database.deleteMessage(id: "m1")
        let remaining = try await database.fetchMessages(chatID: "c1")
        XCTAssertEqual(remaining.map(\.id), ["m2"])

        try await database.deleteMessage(id: "m2")
        let empty = try await database.fetchMessages(chatID: "c1")
        XCTAssertTrue(empty.isEmpty)
    }

    func testChatSearchAndTouch() async throws {
        let database = try AppDatabase(location: .memory)
        try await database.saveChat(ChatRecord(id: "c1", title: "Concept art"))
        try await database.appendMessage(
            MessageRecord(id: "m1", chatID: "c1", role: .user, content: "a dragon arena", sortIndex: 0)
        )

        let byTitle = try await database.fetchChats(search: "Concept")
        XCTAssertEqual(byTitle.map(\.id), ["c1"])
        let byMessage = try await database.fetchChats(search: "dragon")
        XCTAssertEqual(byMessage.map(\.id), ["c1"])
        let missing = try await database.fetchChats(search: "no-such-word")
        XCTAssertTrue(missing.isEmpty)

        try await database.touchChat(id: "c1", modelID: "qwen")
        let touched = try await database.fetchChat(id: "c1")
        XCTAssertEqual(touched?.modelID, "qwen")
    }
}
