import Foundation
import Observation

/// The chat state machine. It owns no inference: it validates a selected model, asks
/// the engine for a session, and folds the typed stream into messages. Storage is
/// reached through `ChatPersistence`, so the request lifecycle can be tested against
/// an in-memory fake instead of GRDB, llama.cpp and SwiftUI.
@MainActor
@Observable
public final class ChatController {
    struct PendingAssistant {
        var message: ChatMessage
        var chatID: String
        var modelID: String
        var usage: UsageEvent?
    }

    /// The request that currently owns the stream. `stop()` reads the chat and model
    /// from here rather than from the current selection, which may have moved on.
    struct ActiveRequest {
        var requestID: UUID
        var assistantID: UUID
        var chatID: String?
        var modelID: String
    }

    // Read-only outside the core module; the request lifecycle extension in this
    // module owns the writes.
    public internal(set) var messages: [ChatMessage] = []
    public var draft = ""
    public var selectedModelID: String?
    public internal(set) var isStreaming = false
    public internal(set) var isSaving = false
    public internal(set) var phase: ChatPhase = .idle
    public internal(set) var error: String?
    public internal(set) var lastUsage: UsageEvent?
    public internal(set) var lastRequestID: UUID?
    public internal(set) var timeToFirstToken: Double?
    public internal(set) var generationSeconds: Double?
    public let history: ChatHistoryStore

    @ObservationIgnored public var onChatOpened: (@MainActor (String?) -> Void)?
    @ObservationIgnored let persistence: any ChatPersistence
    @ObservationIgnored let engines: any ChatEngineProviding
    @ObservationIgnored let generation: any ChatStreaming
    @ObservationIgnored let library: any ChatModelProviding
    @ObservationIgnored var streamTask: Task<Void, Never>?
    @ObservationIgnored var activeRequest: ActiveRequest?
    @ObservationIgnored var stoppedPartial: PendingAssistant?
    @ObservationIgnored var startedAt: Date?
    @ObservationIgnored var firstTokenAt: Date?
    @ObservationIgnored private var chatLoadID: UUID?

    public init(
        engines: any ChatEngineProviding,
        generation: any ChatStreaming,
        library: any ChatModelProviding,
        persistence: (any ChatPersistence)? = nil
    ) {
        // The controller is the only owner of the open chat: the store it exposes for
        // Recent/search is the same object it writes through unless a test supplies a
        // fake, and the views read `currentChat` from the controller either way.
        let store = ChatHistoryStore()
        self.engines = engines
        self.generation = generation
        self.library = library
        self.history = store
        self.persistence = persistence ?? store
    }

    /// Production wiring. Tests use the designated initializer with fakes.
    public convenience init(
        engines: EngineManager,
        generation: GenerationService,
        library: ModelLibrary
    ) {
        self.init(
            engines: engines,
            generation: EngineStreamer(service: generation),
            library: library
        )
    }

    public var availableModels: [LocalModel] { library.models }
    public var selectedModel: LocalModel? {
        if let selectedModelID, let model = library.model(id: selectedModelID) {
            return model
        }
        return library.models.first
    }
    public var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && selectedModel != nil
            && !isStreaming
            && !isSaving
    }
    public var currentChat: ChatRecord? { persistence.currentChat }
    public var currentChatID: String? { persistence.currentChatID }

    public func attachHistory(_ database: AppDatabase) async {
        await history.attach(database)
    }

    public func ensureSelection() {
        if selectedModelID == nil {
            selectedModelID = library.models.first?.id
        }
    }

    public func send() {
        guard streamTask == nil, !isSaving else { return }
        let prompt = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !prompt.isEmpty, let model = selectedModel else { return }

        ensureSelection()
        draft = ""
        error = nil
        lastUsage = nil
        timeToFirstToken = nil
        generationSeconds = nil
        startedAt = Date()
        firstTokenAt = nil
        let requestID = UUID()
        lastRequestID = requestID

        let userMessage = ChatMessage(role: .user, content: prompt)
        messages.append(userMessage)
        let turns = messages
            .filter { $0.role != .system && !$0.content.isEmpty }
            .map { ChatTurn(role: $0.role.rawValue, content: $0.content) }
        let assistantID = UUID()
        let assistantMessage = ChatMessage(id: assistantID, role: .assistant, isStreaming: true)
        messages.append(assistantMessage)

        isStreaming = true
        isSaving = true
        phase = .engine

        streamTask = Task { @MainActor [weak self] in
            guard let self else { return }
            await self.runRequest(
                requestID: requestID,
                model: model,
                prompt: prompt,
                userMessage: userMessage,
                assistantID: assistantID,
                turns: turns
            )
            self.streamTask = nil
            self.isSaving = false
        }
    }

    /// Cancels the active stream but leaves `streamTask` in place until its final
    /// database write finishes, so termination can await it and `canSend` cannot
    /// overlap a write from the previous request. The partial is captured now, with
    /// the request's own chat and model, so switching chats cannot misattribute it.
    public func stop() {
        let wasStreaming = isStreaming
        if let lastUsage, let index = messages.lastIndex(where: { $0.role == .assistant && $0.isStreaming }) {
            messages[index].usage = ChatUsage(event: lastUsage)
        }
        let partial = messages.last { $0.role == .assistant && $0.isStreaming }
        if let partial, let active = activeRequest,
           active.assistantID == partial.id,
           let chatID = active.chatID {
            stoppedPartial = PendingAssistant(
                message: partial,
                chatID: chatID,
                modelID: active.modelID,
                usage: lastUsage
            )
        }
        if wasStreaming {
            streamTask?.cancel()
        }
        isStreaming = false
        if let firstTokenAt {
            generationSeconds = Date().timeIntervalSince(firstTokenAt)
        }
        phase = .idle
        if let index = messages.lastIndex(where: { $0.role == .assistant }) {
            settleAssistant(at: index)
        }
        if stoppedPartial != nil {
            // The request task may now be cancelled, and a cancellation-aware store
            // aborts a write issued from it. Persist the partial from a fresh task,
            // which does not inherit the cancellation.
            Task { @MainActor [weak self] in
                await self?.persistStoppedPartial()
            }
        }
    }

    /// Writes the partial captured by `stop()`, then waits for the active stream/write
    /// task and writes again if another partial appeared. The termination handler
    /// awaits this before stopping engines.
    public func flush() async {
        if isStreaming { stop() }
        // Write first: a task stuck in engine startup must not postpone the write.
        await persistStoppedPartial()
        let task = streamTask
        await task?.value
        await persistStoppedPartial()
    }

    public func newChat() async {
        stop()
        lastRequestID = nil
        activeRequest = nil
        chatLoadID = nil
        persistence.reset()
        messages.removeAll()
        draft = ""
        error = nil
        lastUsage = nil
        timeToFirstToken = nil
        generationSeconds = nil
        startedAt = nil
        firstTokenAt = nil
        phase = .idle
        await persistStoppedPartial()
    }

    public func openChat(id: String) async {
        // Claim the load before any suspension so the most recent click always wins.
        let token = UUID()
        chatLoadID = token
        // A finished reply can still be writing; wait for that write so the transcript
        // read below cannot miss it. A live stream or engine start is not awaited.
        let settling = !isStreaming && streamTask != nil && phase != .idle
        stop()
        lastRequestID = nil
        activeRequest = nil
        await persistStoppedPartial()
        if settling, let task = streamTask {
            await task.value
            await persistStoppedPartial()
        }

        let loaded = await persistence.loadChat(
            id: id,
            shouldCommit: { [weak self] in self?.chatLoadID == token }
        )
        guard chatLoadID == token, let loaded else { return }
        messages = loaded.messages
        onChatOpened?(id)
        if let modelID = loaded.chat.modelID, library.model(id: modelID) != nil {
            selectedModelID = modelID
        }
        error = nil
        lastUsage = nil
        timeToFirstToken = nil
        generationSeconds = nil
        startedAt = nil
        firstTokenAt = nil
        phase = .idle
    }

    public func deleteChat(id: String) async {
        if currentChatID == id { await newChat() }
        await persistence.deleteChat(id: id)
    }

    /// Persists the model chosen for the open chat through the same seam as every
    /// other request-owned write, and keeps the selection in sync for the next chat.
    public func updateCurrentModel(_ modelID: String?) async {
        selectedModelID = modelID
        await persistence.updateCurrentModel(modelID, chatID: currentChatID)
    }
}
