import Foundation

extension ChatController {
    /// Persists a captured assistant snapshot after a normal finish, stop or failure.
    /// Passing the snapshot (rather than looking up the live message array) keeps a
    /// partial reply safe if the user opens another chat before the task unwinds.
    func persistAssistant(
        _ message: ChatMessage,
        deleteIfEmpty: Bool,
        assistantID: UUID,
        chatID: String?,
        modelID: String,
        usage: UsageEvent?
    ) async {
        guard let chatID else { return }
        if deleteIfEmpty {
            await persistence.deleteMessage(id: assistantID.uuidString)
            return
        }
        await persistence.updateAssistant(
            message,
            chatID: chatID,
            modelID: modelID,
            usage: usage
        )
    }

    /// Writes the partial captured by `stop()`. Called before a chat switch and at
    /// termination, so a stopped reply is in storage without waiting for the stream
    /// task to unwind. The slot is cleared first, so a later write is at most a
    /// duplicate of the same text, never a deletion.
    func persistStoppedPartial() async {
        guard let pending = stoppedPartial else { return }
        stoppedPartial = nil
        if pending.message.content.isEmpty, pending.message.reasoning.isEmpty {
            await persistence.deleteMessage(id: pending.message.id.uuidString)
        } else {
            await persistence.updateAssistant(
                pending.message,
                chatID: pending.chatID,
                modelID: pending.modelID,
                usage: pending.usage
            )
        }
    }
}
