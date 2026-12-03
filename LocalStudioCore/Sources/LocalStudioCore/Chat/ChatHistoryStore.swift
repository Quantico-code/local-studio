import Foundation
import Observation

/// A short, deterministic title for a new chat. Kept pure so it can be tested without
/// the database or SwiftUI.
public enum ChatTitle {
    public static func make(from prompt: String, limit: Int = 60) -> String {
        let collapsed = prompt
            .components(separatedBy: .whitespacesAndNewlines)
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard !collapsed.isEmpty else { return "New chat" }
        if collapsed.count <= limit { return collapsed }
        return String(collapsed.prefix(max(1, limit))).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }
}

/// The compact usage record attached to one stored assistant message. Request IDs
/// and timings are informational; token counts are the durable part.
public struct ChatUsage: Codable, Sendable, Equatable {
    public var promptTokens: Int
    public var cachedTokens: Int
    public var completionTokens: Int
    public var reasoningTokens: Int
    public var promptSeconds: Double?
    public var generationSeconds: Double?
    public var timeToFirstTokenSeconds: Double?

    public init(event: UsageEvent) {
        promptTokens = event.promptTokens
        cachedTokens = event.cachedTokens
        completionTokens = event.completionTokens
        reasoningTokens = event.reasoningTokens
        promptSeconds = event.promptSeconds
        generationSeconds = event.generationSeconds
        timeToFirstTokenSeconds = event.timeToFirstTokenSeconds
    }
}

/// Owns the recent-chat index and translates between UI messages and stored records.
/// It is attached only after the database opens, so a storage failure leaves chat
/// usable in memory and visible as an explicit error rather than crashing the app.
@MainActor
@Observable
public final class ChatHistoryStore {
    public private(set) var recentChats: [ChatRecord] = []
    public private(set) var currentChat: ChatRecord?
    public private(set) var isLoading = false
    public private(set) var error: String?
    public private(set) var searchText = ""

    @ObservationIgnored private var database: AppDatabase?
    @ObservationIgnored private var searchTask: Task<Void, Never>?
    @ObservationIgnored private var listRevision = 0
    private let recentLimit = 40

    public init() {}

    public var currentChatID: String? { currentChat?.id }

    public func attach(_ database: AppDatabase) async {
        self.database = database
        await refresh()
    }

    public func reset() {
        currentChat = nil
        searchTask?.cancel()
        isLoading = false
    }

    /// The single owner of search. Each keystroke cancels the previous query, and a
    /// stale result is discarded by the query guard inside `reloadList`.
    public func setSearch(_ text: String) {
        searchText = text
        searchTask?.cancel()
        searchTask = Task { @MainActor [weak self] in
            await self?.refresh()
        }
    }

    public func refresh() async {
        guard database != nil, !Task.isCancelled else { return }
        let query = searchText
        isLoading = true
        await reloadList()
        if !Task.isCancelled, searchText == query { isLoading = false }
    }

    /// Returns the chat to persist into, creating one on the first message. A nil
    /// result means storage is unavailable or the request that asked for it is stale.
    public func beginChat(
        modelID: String?,
        firstPrompt: String,
        shouldCommit: @MainActor () -> Bool = { true }
    ) async -> ChatRecord? {
        guard let database, shouldCommit() else { return nil }
        listRevision += 1
        if let existing = currentChat {
            do {
                if let fetched = try await database.fetchChat(id: existing.id) {
                    guard shouldCommit() else { return nil }
                    var updated = fetched
                    var changed = false
                    if updated.modelID != modelID {
                        updated.modelID = modelID
                        changed = true
                    }
                    if updated.title == "New chat" {
                        updated.title = ChatTitle.make(from: firstPrompt)
                        changed = true
                    }
                    if changed {
                        updated.updatedAt = Date()
                        try await database.saveChat(updated)
                        guard shouldCommit() else { return nil }
                    }
                    listRevision += 1
                    currentChat = updated
                    await reloadList(checkCancellation: false)
                    error = nil
                    return updated
                }
            } catch {
                self.error = "Chat history could not be updated: \(error.localizedDescription)"
                return nil
            }
        }

        let chat = ChatRecord(
            id: UUID().uuidString,
            title: ChatTitle.make(from: firstPrompt),
            modelID: modelID
        )
        guard shouldCommit() else { return nil }
        do {
            try await database.saveChat(chat)
            guard shouldCommit() else {
                _ = try? await database.deleteChat(id: chat.id)
                return nil
            }
            listRevision += 1
            currentChat = chat
            await reloadList(checkCancellation: false)
            error = nil
            return chat
        } catch {
            self.error = "Chat history could not be saved: \(error.localizedDescription)"
            return nil
        }
    }

    public func appendUser(_ message: ChatMessage, chatID: String, modelID: String) async {
        await append(message, chatID: chatID, modelID: modelID, role: .user)
    }

    public func appendAssistantPlaceholder(_ message: ChatMessage, chatID: String, modelID: String) async {
        await append(message, chatID: chatID, modelID: modelID, role: .assistant)
    }

    public func updateAssistant(
        _ message: ChatMessage,
        chatID: String,
        modelID: String,
        usage: UsageEvent?
    ) async {
        guard let database else { return }
        listRevision += 1
        let metrics = usage.map { ChatUsage(event: $0) }
        let metricsJSON = metrics.flatMap { try? JSONEncoder.studio.encode($0) }.map {
            String(decoding: $0, as: UTF8.self)
        }
        do {
            try await database.updateMessage(
                id: message.id.uuidString,
                content: message.content,
                reasoning: message.reasoning.isEmpty ? nil : message.reasoning,
                metricsJSON: metricsJSON
            )
            try await database.touchChat(id: chatID, modelID: modelID.isEmpty ? nil : modelID)
            listRevision += 1
            await reloadList(checkCancellation: false)
            error = nil
        } catch {
            self.error = "The reply could not be saved: \(error.localizedDescription)"
        }
    }

    public func deleteMessage(id: String) async {
        guard let database else { return }
        do {
            try await database.deleteMessage(id: id)
        } catch {
            self.error = "A message could not be removed: \(error.localizedDescription)"
        }
    }

    /// Deletes a chat only when it has no messages. Used when a request goes stale
    /// after creating a chat but before its prompt could be written.
    public func discardChatIfEmpty(id: String) async {
        guard let database else { return }
        listRevision += 1
        do {
            let messages = try await database.fetchMessages(chatID: id)
            guard messages.isEmpty else { return }
            _ = try await database.deleteChat(id: id)
            listRevision += 1
            recentChats.removeAll { $0.id == id }
            if currentChat?.id == id { currentChat = nil }
            await reloadList(checkCancellation: false)
        } catch {
            self.error = "An empty chat could not be removed: \(error.localizedDescription)"
        }
    }

    public func loadChat(
        id: String,
        shouldCommit: @MainActor () -> Bool = { true }
    ) async -> (chat: ChatRecord, messages: [ChatMessage])? {
        guard let database, shouldCommit() else { return nil }
        listRevision += 1
        do {
            guard let chat = try await database.fetchChat(id: id) else { return nil }
            let records = try await database.fetchMessages(chatID: id)
            guard shouldCommit() else { return nil }
            listRevision += 1
            currentChat = chat
            await reloadList(checkCancellation: false)
            error = nil
            let visible = records.filter {
                !($0.role == .assistant && $0.content.isEmpty && ($0.reasoning ?? "").isEmpty)
            }
            return (chat, visible.map(Self.message(from:)))
        } catch {
            self.error = "That chat could not be opened: \(error.localizedDescription)"
            return nil
        }
    }

    public func deleteChat(id: String) async {
        guard let database else { return }
        listRevision += 1
        do {
            _ = try await database.deleteChat(id: id)
            listRevision += 1
            recentChats.removeAll { $0.id == id }
            if currentChat?.id == id { currentChat = nil }
            await reloadList(checkCancellation: false)
            error = nil
        } catch {
            self.error = "That chat could not be deleted: \(error.localizedDescription)"
        }
    }

    public func updateCurrentModel(_ modelID: String?, chatID: String? = nil) async {
        guard let database, let target = chatID ?? currentChat?.id else { return }
        listRevision += 1
        do {
            try await database.touchChat(id: target, modelID: modelID)
            listRevision += 1
            if let chat = try await database.fetchChat(id: target), currentChat?.id == target {
                currentChat = chat
            }
            await reloadList(checkCancellation: false)
        } catch {
            self.error = "The chat model could not be saved: \(error.localizedDescription)"
        }
    }

    private func append(
        _ message: ChatMessage,
        chatID: String,
        modelID: String,
        role: MessageRole
    ) async {
        guard let database else { return }
        listRevision += 1
        do {
            let record = MessageRecord(
                id: message.id.uuidString,
                chatID: chatID,
                role: role,
                content: message.content,
                reasoning: message.reasoning.isEmpty ? nil : message.reasoning,
                modelID: modelID,
                createdAt: message.createdAt,
                sortIndex: 0 // Assigned by appendMessageAtEnd inside the same write.
            )
            try await database.appendMessageAtEnd(record)
            try await database.touchChat(id: chatID, modelID: modelID.isEmpty ? nil : modelID)
            listRevision += 1
            await reloadList(checkCancellation: false)
            error = nil
        } catch {
            self.error = "A message could not be saved: \(error.localizedDescription)"
        }
    }

    /// Reloads the index with the current query so local mutations cannot violate
    /// the search filter or pinned ordering. The open chat is updated in place when
    /// it is present in the result, but is never dropped just because it is older
    /// than the 40-row Recent window or excluded by a search.
    private func reloadList(checkCancellation: Bool = true) async {
        guard let database else { return }
        let query = searchText
        let revision = listRevision
        do {
            let fetched = try await database.fetchChats(search: query, limit: recentLimit)
            guard (!checkCancellation || !Task.isCancelled), searchText == query, revision == listRevision else { return }
            recentChats = fetched
            if let currentID = currentChat?.id,
               let updated = fetched.first(where: { $0.id == currentID }) {
                currentChat = updated
            }
            error = nil
        } catch {
            guard searchText == query, revision == listRevision else { return }
            self.error = "Chat history could not be read: \(error.localizedDescription)"
        }
    }

    private nonisolated static func message(from record: MessageRecord) -> ChatMessage {
        ChatMessage(
            id: UUID(uuidString: record.id) ?? UUID(),
            role: {
                switch record.role {
                case .system: return .system
                case .user: return .user
                case .assistant, .tool: return .assistant
                }
            }(),
            content: record.content,
            reasoning: record.reasoning ?? "",
            createdAt: record.createdAt,
            usage: record.metricsJSON.flatMap { json in
                try? JSONDecoder.studio.decode(ChatUsage.self, from: Data(json.utf8))
            }
        )
    }
}
