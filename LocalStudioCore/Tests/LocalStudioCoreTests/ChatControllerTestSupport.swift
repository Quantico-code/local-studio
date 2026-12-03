import Foundation
import LocalStudioCore

/// A one-shot gate a test opens explicitly, so lifecycle checks never depend on
/// sleeps or on real engine timing.
@MainActor
final class TestGate {
    private var waiters: [CheckedContinuation<Void, Never>] = []
    private var isOpen = false
    private(set) var waitingCount = 0

    func wait() async {
        if isOpen { return }
        waitingCount += 1
        await withCheckedContinuation { continuation in
            waiters.append(continuation)
        }
        waitingCount -= 1
    }

    func open() {
        isOpen = true
        let pending = waiters
        waiters.removeAll()
        for waiter in pending {
            waiter.resume()
        }
    }
}

/// Yields to the controller tasks until `condition` holds. Bounded so a broken
/// lifecycle fails the assertion instead of hanging the test run.
@MainActor
@discardableResult
func waitUntil(
    _ condition: @MainActor () -> Bool,
    iterations: Int = 20_000
) async -> Bool {
    for _ in 0..<iterations {
        if condition() { return true }
        await Task.yield()
    }
    return condition()
}

/// In-memory stand-in for `ChatHistoryStore`. It records exactly what the controller
/// asked it to write, and can hold `beginChat`/`loadChat` so switching races are
/// reproducible instead of timing-dependent.
@MainActor
final class FakeChatPersistence: ChatPersistence {
    struct StoredChat: Equatable {
        var id: String
        var title: String
        var modelID: String?
    }

    struct StoredMessage: Equatable {
        var id: String
        var chatID: String
        var role: ChatMessage.Role
        var content: String
        var reasoning: String
        var usage: ChatUsage?
    }

    private(set) var chats: [StoredChat] = []
    private(set) var messages: [StoredMessage] = []
    private(set) var deletedMessageIDs: [String] = []
    private(set) var currentChatID: String?

    var holdsBeginChat = false
    var holdsLoadChat = false
    var holdsUpdate = false
    var honorsCancellation = false
    private(set) var cancelledWriteCount = 0
    private(set) var loadCount = 0
    let beginGate = TestGate()
    let loadGate = TestGate()
    let updateGate = TestGate()

    func seedChat(id: String, title: String) {
        chats.append(StoredChat(id: id, title: title, modelID: nil))
    }

    func seedMessage(
        id: String = UUID().uuidString,
        chatID: String,
        role: ChatMessage.Role,
        content: String
    ) {
        messages.append(
            StoredMessage(id: id, chatID: chatID, role: role, content: content, reasoning: "", usage: nil)
        )
    }

    func messages(in chatID: String) -> [StoredMessage] {
        messages.filter { $0.chatID == chatID }
    }

    var currentChat: ChatRecord? {
        guard let currentChatID, let chat = chats.first(where: { $0.id == currentChatID }) else {
            return nil
        }
        return record(for: chat)
    }

    // MARK: - ChatPersistence

    func beginChat(
        modelID: String?,
        firstPrompt: String,
        shouldCommit: @MainActor () -> Bool
    ) async -> ChatRecord? {
        if holdsBeginChat {
            await beginGate.wait()
        }
        guard shouldCommit() else { return nil }
        if let currentChatID, let index = chats.firstIndex(where: { $0.id == currentChatID }) {
            if chats[index].title == "New chat" {
                chats[index].title = ChatTitle.make(from: firstPrompt)
            }
            if let modelID {
                chats[index].modelID = modelID
            }
            return record(for: chats[index])
        }
        let chat = StoredChat(
            id: UUID().uuidString,
            title: ChatTitle.make(from: firstPrompt),
            modelID: modelID
        )
        chats.append(chat)
        currentChatID = chat.id
        return record(for: chat)
    }

    func appendUser(_ message: ChatMessage, chatID: String, modelID: String) async {
        append(message, chatID: chatID)
    }

    func appendAssistantPlaceholder(_ message: ChatMessage, chatID: String, modelID: String) async {
        append(message, chatID: chatID)
    }

    func updateAssistant(
        _ message: ChatMessage,
        chatID: String,
        modelID: String,
        usage: UsageEvent?
    ) async {
        if honorsCancellation, Task.isCancelled {
            cancelledWriteCount += 1
            return
        }
        if holdsUpdate {
            await updateGate.wait()
        }
        guard let index = messages.firstIndex(where: { $0.id == message.id.uuidString }) else { return }
        messages[index].content = message.content
        messages[index].reasoning = message.reasoning
        messages[index].usage = usage.map { ChatUsage(event: $0) }
    }

    func deleteMessage(id: String) async {
        deletedMessageIDs.append(id)
        messages.removeAll { $0.id == id }
    }

    func discardChatIfEmpty(id: String) async {
        guard messages(in: id).isEmpty else { return }
        chats.removeAll { $0.id == id }
        if currentChatID == id {
            currentChatID = nil
        }
    }

    func loadChat(
        id: String,
        shouldCommit: @MainActor () -> Bool
    ) async -> (chat: ChatRecord, messages: [ChatMessage])? {
        loadCount += 1
        if holdsLoadChat {
            await loadGate.wait()
        }
        guard shouldCommit() else { return nil }
        guard let chat = chats.first(where: { $0.id == id }) else { return nil }
        currentChatID = chat.id
        let loaded = messages(in: id).map { stored in
            ChatMessage(
                id: UUID(uuidString: stored.id) ?? UUID(),
                role: stored.role,
                content: stored.content,
                reasoning: stored.reasoning,
                usage: stored.usage
            )
        }
        return (record(for: chat), loaded)
    }

    func deleteChat(id: String) async {
        chats.removeAll { $0.id == id }
        messages.removeAll { $0.chatID == id }
        if currentChatID == id {
            currentChatID = nil
        }
    }

    func updateCurrentModel(_ modelID: String?, chatID: String?) async {
        guard let target = chatID ?? currentChatID,
              let index = chats.firstIndex(where: { $0.id == target }) else { return }
        chats[index].modelID = modelID
    }

    func reset() {
        currentChatID = nil
    }

    // MARK: - Helpers

    private func append(_ message: ChatMessage, chatID: String) {
        let stored = StoredMessage(
            id: message.id.uuidString,
            chatID: chatID,
            role: message.role,
            content: message.content,
            reasoning: message.reasoning,
            usage: nil
        )
        if let index = messages.firstIndex(where: { $0.id == stored.id }) {
            messages[index] = stored
        } else {
            messages.append(stored)
        }
    }

    private func record(for chat: StoredChat) -> ChatRecord {
        ChatRecord(id: chat.id, title: chat.title, modelID: chat.modelID)
    }
}

struct TestFailure: Error {}

@MainActor
final class FakeChatEngine: ChatEngineProviding {
    var failure: Error?
    var holdsSession = false
    let sessionGate = TestGate()

    func ensureSession(for model: LocalModel, contextSize: Int) async throws -> EngineSession {
        if holdsSession {
            await sessionGate.wait()
        }
        if let failure {
            throw failure
        }
        return EngineSession(
            engineID: .llamaCpp,
            baseURL: URL(string: "http://127.0.0.1:8099/v1")!,
            apiKey: "test-key",
            modelID: model.id,
            processID: 1,
            logURL: URL(fileURLWithPath: "/tmp/local-studio-test-llama.log")
        )
    }
}

@MainActor
final class FakeChatLibrary: ChatModelProviding {
    var models: [LocalModel]

    init(_ models: [LocalModel] = [.fixture()]) {
        self.models = models
    }

    func model(id: String?) -> LocalModel? {
        guard let id else { return nil }
        return models.first { $0.id == id }
    }
}

/// Scripted stream. Deltas arrive after a yield, and the stream stays open until the
/// test calls `finish()`, so a test can inspect the in-flight state first.
@MainActor
final class FakeChatStreamer: ChatStreaming {
    private let script: [GenerationDelta]
    private(set) var requestCount = 0
    private var continuation: AsyncThrowingStream<GenerationDelta, Error>.Continuation?

    init(script: [GenerationDelta] = []) {
        self.script = script
    }

    func stream(
        session: EngineSession,
        modelID: String,
        messages: [ChatTurn],
        options: GenerationOptions,
        requestID: UUID
    ) async -> AsyncThrowingStream<GenerationDelta, Error> {
        requestCount += 1
        var captured: AsyncThrowingStream<GenerationDelta, Error>.Continuation?
        let stream = AsyncThrowingStream<GenerationDelta, Error> { captured = $0 }
        guard let continuation = captured else { return stream }
        self.continuation = continuation
        let script = script
        Task { @MainActor in
            for delta in script {
                await Task.yield()
                continuation.yield(delta)
            }
        }
        return stream
    }

    func finish() {
        continuation?.yield(.finished(reason: nil))
        continuation?.finish()
        continuation = nil
    }
}

extension LocalModel {
    static func fixture(id: String = "test-model") -> LocalModel {
        LocalModel(
            id: id,
            displayName: "Test Model",
            path: URL(fileURLWithPath: "/tmp/\(id).gguf"),
            format: "gguf",
            sizeBytes: 0,
            contextWindow: 4_096
        )
    }
}

@MainActor
func makeChatController(
    persistence: FakeChatPersistence,
    streamer: FakeChatStreamer
) -> ChatController {
    makeChatController(
        persistence: persistence,
        streamer: streamer,
        engine: FakeChatEngine()
    )
}

@MainActor
func makeChatController(
    persistence: FakeChatPersistence,
    streamer: FakeChatStreamer,
    engine: FakeChatEngine
) -> ChatController {
    ChatController(
        engines: engine,
        generation: streamer,
        library: FakeChatLibrary(),
        persistence: persistence
    )
}
