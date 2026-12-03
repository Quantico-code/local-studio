import XCTest
@testable import LocalStudioCore

final class ChatHistoryStoreTests: XCTestCase {
    @MainActor
    func testCreatePersistResumeSearchAndDelete() async throws {
        let database = try AppDatabase(location: .memory)
        let store = ChatHistoryStore()
        await store.attach(database)

        let created = await store.beginChat(modelID: "qwen", firstPrompt: "  make a game  ")
        let chat = try XCTUnwrap(created)
        XCTAssertEqual(chat.title, "make a game")
        XCTAssertEqual(store.currentChatID, chat.id)

        let user = ChatMessage(role: .user, content: "a dragon arena")
        await store.appendUser(user, chatID: chat.id, modelID: "qwen")
        let assistant = ChatMessage(role: .assistant, content: "draft", reasoning: "thinking")
        await store.appendAssistantPlaceholder(assistant, chatID: chat.id, modelID: "qwen")
        await store.updateAssistant(
            ChatMessage(id: assistant.id, role: .assistant, content: "final", reasoning: "thinking"),
            chatID: chat.id,
            modelID: "qwen",
            usage: UsageEvent(
                requestID: UUID(),
                promptTokens: 11,
                completionTokens: 7,
                generationSeconds: 1.5
            )
        )

        let loaded = await store.loadChat(id: chat.id)
        let resumed = try XCTUnwrap(loaded)
        XCTAssertEqual(resumed.messages.map(\.content), ["a dragon arena", "final"])
        XCTAssertEqual(resumed.messages.last?.usage?.completionTokens, 7)
        XCTAssertEqual(resumed.messages.last?.usage?.promptTokens, 11)
        XCTAssertEqual(store.recentChats.first?.id, chat.id)

        store.setSearch("dragon")
        await store.refresh()
        XCTAssertEqual(store.recentChats.map(\.id), [chat.id])
        store.setSearch("missing")
        await store.refresh()
        XCTAssertTrue(store.recentChats.isEmpty)
        store.setSearch("")
        await store.refresh()

        await store.deleteChat(id: chat.id)
        XCTAssertTrue(store.recentChats.isEmpty)
        XCTAssertNil(store.currentChatID)
    }

    @MainActor
    func testSearchListAndStaleCommitDoNotChangeSelection() async throws {
        let database = try AppDatabase(location: .memory)
        let store = ChatHistoryStore()
        await store.attach(database)

        let alphaResult = await store.beginChat(modelID: "qwen", firstPrompt: "Alpha chat")
        let alpha = try XCTUnwrap(alphaResult)
        store.reset()
        let betaResult = await store.beginChat(modelID: "qwen", firstPrompt: "Beta chat")
        let beta = try XCTUnwrap(betaResult)

        store.setSearch("Alpha")
        await store.refresh()
        XCTAssertEqual(store.recentChats.map(\.id), [alpha.id])

        await store.appendUser(
            ChatMessage(role: .user, content: "this update must not enter the Alpha search"),
            chatID: beta.id,
            modelID: "qwen"
        )
        XCTAssertEqual(store.recentChats.map(\.id), [alpha.id])

        let stale = await store.beginChat(
            modelID: "qwen",
            firstPrompt: "stale",
            shouldCommit: { false }
        )
        XCTAssertNil(stale)
        let chatCount = try await database.fetchChats().count
        XCTAssertEqual(chatCount, 2)
        XCTAssertEqual(store.currentChatID, beta.id)

        let staleLoad = await store.loadChat(id: alpha.id, shouldCommit: { false })
        XCTAssertNil(staleLoad)
        XCTAssertEqual(store.currentChatID, beta.id)

        store.setSearch("Beta")
        await store.refresh()
        await store.deleteChat(id: beta.id)
        XCTAssertTrue(store.recentChats.isEmpty)
        XCTAssertNil(store.currentChatID)
    }
}
