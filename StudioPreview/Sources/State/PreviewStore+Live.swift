import Combine
import Foundation

extension PreviewStore {
    func beginHarnessReply() {
        usingHarness = true
        liveStart = Date()
        liveAssistantID = nil
        liveUsageTokens = nil
        liveUsageSeconds = nil
        lastPromptTokens = 0
        lastCompletionTokens = 0
        liveTokenCount = 0
        liveTokensPerSecond = 0
        lastError = nil
        isStreaming = true
        phase = .engine

        let turns = messages.map { message in
            ChatTurn(role: message.role == .user ? "user" : "assistant", content: message.content)
        }
        let harness = HarnessStore.shared
        log("chat · \(harness.activeName) · \(harness.activeModel)")
        harness.send(
            messages: turns,
            onPhase: { [weak self] next in
                guard let self, self.isStreaming, self.usingHarness else { return }
                self.phase = next
            },
            onDelta: { [weak self] delta in
                self?.appendLiveDelta(delta)
            },
            onUsage: { [weak self] tokens, seconds, promptTokens in
                self?.applyLiveUsage(tokens: tokens, seconds: seconds, promptTokens: promptTokens)
            },
            onDone: { [weak self] in
                self?.finishLiveReply()
            },
            onError: { [weak self] message in
                self?.failLiveReply(message)
            }
        )
    }

    func appendLiveDelta(_ delta: String) {
        guard isStreaming, usingHarness else { return }
        if liveAssistantID == nil {
            let message = DemoMessage(role: .assistant, content: "", isStreaming: true)
            liveAssistantID = message.id
            messages.append(message)
            phase = .firstToken
        }
        guard let id = liveAssistantID,
              let index = messages.firstIndex(where: { $0.id == id })
        else { return }
        messages[index].content += delta
        phase = .write
        let count = max(1, messages[index].content.count / 4)
        let elapsed = max(0.2, Date().timeIntervalSince(liveStart))
        liveTokenCount = count
        liveTokensPerSecond = Double(count) / elapsed
    }

    func applyLiveUsage(tokens: Int, seconds: Double?, promptTokens: Int?) {
        guard isStreaming else { return }
        if let promptTokens, promptTokens > 0 {
            lastPromptTokens = promptTokens
        }
        guard tokens > 0 else { return }
        let duration = seconds ?? max(0.1, Date().timeIntervalSince(liveStart))
        liveUsageTokens = tokens
        liveUsageSeconds = duration
        liveTokenCount = tokens
        liveTokensPerSecond = Double(tokens) / max(0.1, duration)
        lastCompletionTokens = tokens
        lastSeconds = duration
        if let id = liveAssistantID,
           let index = messages.firstIndex(where: { $0.id == id }) {
            messages[index].tokens = tokens
            messages[index].seconds = duration
            messages[index].tokensEstimated = false
        }
    }

    func finalizeLivePartial() {
        guard let id = liveAssistantID,
              let index = messages.firstIndex(where: { $0.id == id })
        else { return }
        let measured = liveUsageTokens
        let tokens = measured ?? max(1, messages[index].content.count / 4)
        let seconds = liveUsageSeconds ?? max(0.1, Date().timeIntervalSince(liveStart))
        messages[index].isStreaming = false
        messages[index].tokens = tokens
        messages[index].seconds = seconds
        // A character count is an estimate; the transcript labels it as one.
        messages[index].tokensEstimated = measured == nil
        lastCompletionTokens = tokens
        lastSeconds = seconds
        liveTokenCount = tokens
        liveTokensPerSecond = Double(tokens) / max(0.1, seconds)
        liveAssistantID = nil
        usingHarness = false
    }

    func finishLiveReply() {
        guard isStreaming, usingHarness else { return }
        isStreaming = false
        finalizeLivePartial()
        phase = .done
        log("chat · harness stream finished")
        commitCurrentChat()
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            guard let self, !self.isStreaming, self.phase == .done else { return }
            self.phase = .idle
        }
    }

    func failLiveReply(_ message: String) {
        guard usingHarness else { return }
        isStreaming = false
        lastError = message
        if let id = liveAssistantID,
           let index = messages.firstIndex(where: { $0.id == id }) {
            messages[index].isStreaming = false
            if !messages[index].content.isEmpty { messages[index].content += "\n\n" }
            messages[index].content += "**Harness error**\n\n\(message)"
        } else {
            messages.append(DemoMessage(role: .assistant, content: "**Harness error**\n\n\(message)"))
        }
        liveAssistantID = nil
        usingHarness = false
        phase = .failed
        log("chat · harness error: \(message.prefix(140))")
        commitCurrentChat()
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
            guard let self, self.phase == .failed else { return }
            self.phase = .idle
        }
    }

}
