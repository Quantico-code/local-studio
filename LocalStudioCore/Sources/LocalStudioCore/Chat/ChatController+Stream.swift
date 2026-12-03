import Foundation

/// The request lifecycle: storage, engine session, stream, and one final write.
/// `lastRequestID` only decides whether the visible state may still be updated; a
/// reply that already reached the screen is persisted even after the user switches.
extension ChatController {
    func runRequest(
        requestID: UUID,
        model: LocalModel,
        prompt: String,
        userMessage: ChatMessage,
        assistantID: UUID,
        turns: [ChatTurn]
    ) async {
        let chat = await persistence.beginChat(
            modelID: model.id,
            firstPrompt: prompt,
            shouldCommit: { [weak self] in self?.lastRequestID == requestID }
        )
        guard lastRequestID == requestID else {
            if let chatID = chat?.id {
                await persistence.discardChatIfEmpty(id: chatID)
            }
            return
        }
        let chatID = chat?.id
        activeRequest = ActiveRequest(
            requestID: requestID,
            assistantID: assistantID,
            chatID: chatID,
            modelID: model.id
        )
        if let chatID {
            onChatOpened?(chatID)
            await persistence.appendUser(userMessage, chatID: chatID, modelID: model.id)
            await persistence.appendAssistantPlaceholder(
                ChatMessage(id: assistantID, role: .assistant, isStreaming: true),
                chatID: chatID,
                modelID: model.id
            )
            // Stopping during the first save keeps the prompt and drops the
            // placeholder that never received a token.
            if Task.isCancelled {
                if lastRequestID == requestID {
                    finish(assistantID: assistantID, finalPhase: .idle)
                }
                if stoppedPartial?.message.id == assistantID {
                    stoppedPartial = nil
                }
                await persistence.deleteMessage(id: assistantID.uuidString)
                clearActiveRequest(requestID: requestID)
                return
            }
        }

        var requestUsage: UsageEvent?
        func settle(_ finalPhase: ChatPhase, error: Error? = nil) async {
            await completeRequest(
                assistantID: assistantID,
                requestID: requestID,
                chatID: chatID,
                modelID: model.id,
                finalPhase: finalPhase,
                error: error,
                usage: requestUsage
            )
        }
        do {
            phase = .load
            let session = try await engines.ensureSession(for: model, contextSize: model.contextWindow)
            phase = .read

            let options = GenerationOptions(
                maxTokens: max(1_024, min(model.contextWindow / 4, 16_384)),
                reasoningEffort: nil,
                enableThinking: nil
            )
            let stream = await generation.stream(
                session: session,
                modelID: model.displayName,
                messages: turns,
                options: options,
                requestID: requestID
            )

            for try await delta in stream {
                try Task.checkCancellation()
                guard lastRequestID == requestID else {
                    // The user moved on. The text received so far is still theirs,
                    // so finish this request's own write before returning.
                    await settle(.idle)
                    return
                }
                switch delta {
                case .content(let text):
                    noteFirstToken()
                    phase = .write
                    append(text, reasoning: false, to: assistantID)
                case .reasoning(let text):
                    noteFirstToken()
                    phase = .think
                    append(text, reasoning: true, to: assistantID)
                case .usage(let usage):
                    lastUsage = usage
                    requestUsage = usage
                case .finished:
                    break
                }
            }

            // Cancelling an AsyncThrowingStream ends its iteration without throwing;
            // never write from the cancelled request task, which a cancellation-aware
            // store would abort. The stop drain owns the captured partial.
            guard !Task.isCancelled else {
                clearActiveRequest(requestID: requestID)
                return
            }
            await settle(.done)
        } catch is CancellationError {
            // stop() cancelled this request and owns its captured partial. Writing
            // from this cancelled task could be aborted by the store, so the stop
            // drain persists it instead.
            clearActiveRequest(requestID: requestID)
        } catch {
            await settle(.error, error: error)
        }
    }

    /// Writes the reply exactly once and only updates the visible state while this
    /// request still owns it. A missing snapshot means a newer action already cleared
    /// the screen and persisted the partial, so nothing is deleted here.
    func completeRequest(
        assistantID: UUID,
        requestID: UUID,
        chatID: String?,
        modelID: String,
        finalPhase: ChatPhase,
        error: Error?,
        usage: UsageEvent?
    ) async {
        let pending = stoppedPartial?.message.id == assistantID ? stoppedPartial : nil
        if pending != nil { stoppedPartial = nil }
        let snapshot = messages.first { $0.id == assistantID } ?? pending?.message
        let resolvedUsage = usage ?? pending?.usage
        attachUsage(resolvedUsage, to: assistantID)
        if lastRequestID == requestID {
            if let error {
                fail(error, assistantID: assistantID)
            } else {
                finish(assistantID: assistantID, finalPhase: finalPhase)
            }
        }
        clearActiveRequest(requestID: requestID)
        guard let snapshot else { return }
        await persistAssistant(
            snapshot,
            deleteIfEmpty: snapshot.content.isEmpty && snapshot.reasoning.isEmpty,
            assistantID: assistantID,
            chatID: chatID,
            modelID: modelID,
            usage: resolvedUsage
        )
    }

    func clearActiveRequest(requestID: UUID) {
        if activeRequest?.requestID == requestID {
            activeRequest = nil
        }
    }

    func noteFirstToken() {
        guard firstTokenAt == nil else { return }
        let now = Date()
        firstTokenAt = now
        if let startedAt {
            timeToFirstToken = now.timeIntervalSince(startedAt)
        }
    }

    func append(_ text: String, reasoning: Bool, to id: UUID) {
        guard let index = messages.firstIndex(where: { $0.id == id }) else { return }
        if reasoning {
            messages[index].reasoning.append(text)
        } else {
            messages[index].content.append(text)
        }
    }

    func attachUsage(_ usage: UsageEvent?, to id: UUID) {
        guard let usage, let index = messages.firstIndex(where: { $0.id == id }) else { return }
        messages[index].usage = ChatUsage(event: usage)
    }

    /// Marks one assistant settled, dropping it when it never received text.
    func settleAssistant(at index: Int) {
        messages[index].isStreaming = false
        if messages[index].content.isEmpty, messages[index].reasoning.isEmpty {
            messages.remove(at: index)
        }
    }

    func finish(assistantID: UUID, finalPhase: ChatPhase) {
        if let index = messages.firstIndex(where: { $0.id == assistantID }) {
            settleAssistant(at: index)
        }
        if let firstTokenAt {
            generationSeconds = Date().timeIntervalSince(firstTokenAt)
        }
        isStreaming = false
        phase = finalPhase
    }

    func fail(_ error: Error, assistantID: UUID) {
        if let index = messages.firstIndex(where: { $0.id == assistantID }) {
            settleAssistant(at: index)
        }
        if let firstTokenAt {
            generationSeconds = Date().timeIntervalSince(firstTokenAt)
        }
        self.error = error.localizedDescription
        isStreaming = false
        phase = .error
    }
}
