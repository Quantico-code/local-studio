import Foundation

/// The request-owned slice of chat storage. `ChatController` talks only to this seam,
/// so its request lifecycle can be exercised against an in-memory fake instead of
/// GRDB, a SQLite file and a real engine.
@MainActor
public protocol ChatPersistence: AnyObject {
    var currentChat: ChatRecord? { get }
    var currentChatID: String? { get }

    func beginChat(
        modelID: String?,
        firstPrompt: String,
        shouldCommit: @MainActor () -> Bool
    ) async -> ChatRecord?

    func appendUser(_ message: ChatMessage, chatID: String, modelID: String) async
    func appendAssistantPlaceholder(_ message: ChatMessage, chatID: String, modelID: String) async
    func updateAssistant(
        _ message: ChatMessage,
        chatID: String,
        modelID: String,
        usage: UsageEvent?
    ) async
    func deleteMessage(id: String) async
    func discardChatIfEmpty(id: String) async
    func loadChat(
        id: String,
        shouldCommit: @MainActor () -> Bool
    ) async -> (chat: ChatRecord, messages: [ChatMessage])?
    func deleteChat(id: String) async
    func updateCurrentModel(_ modelID: String?, chatID: String?) async
    func reset()
}

/// The production store is the only conformer: its method signatures already match
/// the protocol one for one.
extension ChatHistoryStore: ChatPersistence {}
