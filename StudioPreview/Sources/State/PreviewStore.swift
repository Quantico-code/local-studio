import Combine
import Foundation
import SwiftUI

enum ChatPhase: String {
    case idle
    case engine
    case load
    case read
    case firstToken
    case think
    case write
    case done
    case failed

    var title: String {
        switch self {
        case .idle: return "Ready"
        case .engine: return "Starting engine"
        case .load: return "Loading model"
        case .read: return "Reading prompt"
        case .firstToken: return "First token"
        case .think: return "Thinking"
        case .write: return "Writing"
        case .done: return "Done"
        case .failed: return "Harness error"
        }
    }

    var symbol: String {
        switch self {
        case .idle: return "circle"
        case .engine: return "power"
        case .load: return "cube.box"
        case .read: return "text.alignleft"
        case .firstToken: return "bolt"
        case .think: return "brain"
        case .write: return "pencil"
        case .done: return "checkmark.circle"
        case .failed: return "exclamationmark.triangle"
        }
    }

    var isLive: Bool {
        switch self {
        case .engine, .load, .read, .firstToken, .think, .write: return true
        case .idle, .done, .failed: return false
        }
    }
}

/// All shell state in one observable object: selection, panels, the sample
/// conversation, the simulated team run and the chosen theme. No engine and no
/// database; network traffic only leaves the Mac through the chosen harness or
/// the Browser page.
final class PreviewStore: ObservableObject {
    static let shared = PreviewStore()

    @Published var themeMode: ThemeMode {
        didSet { defaults.set(themeMode.rawValue, forKey: Self.themeKey) }
    }
    @Published var page: WorkspacePage = .chat
    @Published var inspectorVisible = true
    @Published var previewVisible = false
    @Published var chats: [DemoChat] = DemoData.chats
    @Published var currentChatID: UUID?
    @Published var currentTitle = "Title screen · cold light"
    @Published var messages: [DemoMessage] = DemoData.initialMessages
    @Published var draft = ""
    @Published var phase: ChatPhase = .idle
    @Published var isStreaming = false
    @Published var modelName = "Qwen3.8-Flash-Next"
    @Published var modelFile = "Qwen3.8-Flash-Next-STQ-2.75bpw.gguf"
    @Published var lastPromptTokens = 412
    @Published var lastCompletionTokens = 96
    @Published var lastSeconds = 1.8
    @Published var liveTokensPerSecond: Double = 0
    @Published var liveTokenCount = 0
    @Published var goalDraft = "A cold-light title screen for a small exploration game: one ridge, one figure, a slow parallax drift, and a playable loop that starts the game."
    @Published var jobs: [DemoJob] = DemoData.jobs
    @Published var teamRunning = false
    @Published var selectedRoleID: String? = "director"
    @Published var selectedJobID: String?
    @Published var selectedMode: ChatMode = .chat
    @Published var defaultMode: ChatMode = .chat
    @Published var idleUnload = 15
    @Published var sendWithReturn = true
    @Published var eventLog: [String] = [
        "launch · hardware scan complete",
        "settings · appearance restored",
        "harness · select a route to go live"
    ]
    @Published var lastError: String?

    private let defaults = UserDefaults.standard
    private static let themeKey = "preview.theme"
    private var streamTimer: Timer?
    private var streamStart = Date()
    private var pendingWords: [String] = []
    private var assistantID: UUID?
    private var jobTimer: Timer?
    var usingHarness = false
    var liveStart = Date()
    var liveAssistantID: UUID?
    var liveUsageTokens: Int?
    var liveUsageSeconds: Double?

    var theme: Theme {
        Theme.resolve(mode: themeMode, system: systemScheme)
    }

    var systemScheme: ColorScheme = .dark

    var isAnimated: Bool { theme.ambient.isAnimated }

    var canSend: Bool {
        !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isStreaming
    }

    init() {
        let saved = defaults.string(forKey: Self.themeKey).flatMap(ThemeMode.init(rawValue:))
        themeMode = saved ?? .inferno
        // `--page=<rawValue>` opens a page directly; used to check every screen
        // without clicking through the sidebar.
        if let argument = CommandLine.arguments.first(where: { $0.hasPrefix("--page=") }),
           let selected = WorkspacePage(rawValue: String(argument.dropFirst("--page=".count))) {
            page = selected
        }
        if CommandLine.arguments.contains("--preview") {
            previewVisible = true
        }
        // A live harness starts on a blank chat: the shipped transcript is a
        // sample, and mixing it with real tokens would misreport the session.
        if !HarnessStore.shared.isSample {
            messages = []
            currentTitle = "New chat"
            lastPromptTokens = 0
            lastCompletionTokens = 0
            lastSeconds = 0
        }
    }

    // MARK: - Chat

    func send() {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isStreaming else { return }
        draft = ""
        messages.append(DemoMessage(role: .user, content: text))
        if HarnessStore.shared.isSample {
            beginReply(for: text)
        } else {
            beginHarnessReply()
        }
    }

    func stop() {
        guard isStreaming else {
            phase = .idle
            return
        }
        if usingHarness {
            HarnessStore.shared.cancel()
            finalizeLivePartial()
            usingHarness = false
            isStreaming = false
            phase = .idle
            commitCurrentChat()
            log("chat · harness run stopped by the user")
            return
        }
        streamTimer?.invalidate()
        streamTimer = nil
        finishStreaming(save: true)
        phase = .idle
        log("chat · stopped by the user")
    }

    func newChat() {
        stop()
        messages = []
        currentChatID = nil
        currentTitle = "New chat"
        phase = .idle
        page = .chat
    }

    func openChat(_ chat: DemoChat) {
        stop()
        currentChatID = chat.id
        currentTitle = chat.title
        messages = chat.messages
        phase = .idle
        page = .chat
    }

    private func beginReply(for prompt: String) {
        usingHarness = false
        let reply = DemoData.replies[abs(prompt.hashValue % 997) % DemoData.replies.count]
        pendingWords = reply.split(separator: " ").map(String.init)
        assistantID = nil
        liveTokenCount = 0
        liveTokensPerSecond = 0
        isStreaming = true
        phase = .engine
        streamStart = Date()
        log("engine · starting llama-server on 127.0.0.1")
        streamTimer?.invalidate()
        let timer = Timer(timeInterval: 0.045, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        streamTimer = timer
    }

    private func tick() {
        let elapsed = Date().timeIntervalSince(streamStart)
        if elapsed < 0.45 {
            phase = .engine
            return
        }
        if elapsed < 0.75 {
            phase = .load
            return
        }
        if elapsed < 1.0 {
            phase = .read
            return
        }
        if assistantID == nil {
            let message = DemoMessage(role: .assistant, content: "", isStreaming: true)
            assistantID = message.id
            messages.append(message)
            phase = .firstToken
            return
        }
        guard let id = assistantID, let index = messages.firstIndex(where: { $0.id == id }) else { return }
        phase = .write
        let chunk = pendingWords.prefix(3)
        pendingWords.removeFirst(min(3, pendingWords.count))
        if chunk.isEmpty {
            finishStreaming(save: true)
            return
        }
        messages[index].content += (messages[index].content.isEmpty ? "" : " ") + chunk.joined(separator: " ")
        liveTokenCount = messages[index].content.split(separator: " ").count
        liveTokensPerSecond = Double(liveTokenCount) / max(0.1, elapsed - 1.0)
        if pendingWords.isEmpty {
            finishStreaming(save: true)
        }
    }

    private func finishStreaming(save: Bool) {
        isStreaming = false
        streamTimer?.invalidate()
        streamTimer = nil
        if let id = assistantID, let index = messages.firstIndex(where: { $0.id == id }) {
            messages[index].isStreaming = false
            messages[index].tokens = max(24, messages[index].content.split(separator: " ").count)
            messages[index].seconds = max(0.8, Date().timeIntervalSince(streamStart) - 1.0)
            lastCompletionTokens = messages[index].tokens
            lastSeconds = messages[index].seconds
            liveTokensPerSecond = Double(messages[index].tokens) / max(0.1, messages[index].seconds)
            liveTokenCount = messages[index].tokens
        }
        assistantID = nil
        pendingWords = []
        phase = .done
        log("engine · generation finished")
        if save { commitCurrentChat() }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.4) { [weak self] in
            guard let self, !self.isStreaming, self.phase == .done else { return }
            self.phase = .idle
        }
    }

    func commitCurrentChat() {
        guard let lastUser = messages.last(where: { $0.role == .user }) else { return }
        let title = String(lastUser.content.prefix(42))
        if let id = currentChatID, let index = chats.firstIndex(where: { $0.id == id }) {
            chats[index].messages = messages
            chats[index].updated = Date()
        } else {
            let chat = DemoChat(id: UUID(), title: title, updated: Date(), messages: messages)
            currentChatID = chat.id
            chats.insert(chat, at: 0)
        }
        currentTitle = title
    }

    // MARK: - Team

    func toggleTeam() {
        if teamRunning {
            teamRunning = false
            jobTimer?.invalidate()
            jobTimer = nil
            log("agents · team stopped")
            return
        }
        jobs = DemoData.jobs
        teamRunning = true
        log("agents · scheduler started with 8 roles")
        let timer = Timer(timeInterval: 0.9, repeats: true) { [weak self] _ in
            self?.advanceJobs()
        }
        RunLoop.main.add(timer, forMode: .common)
        jobTimer = timer
    }

    private func advanceJobs() {
        for index in jobs.indices where jobs[index].status == .running {
            jobs[index].progress = min(1, jobs[index].progress + 0.16)
            if jobs[index].progress >= 1 {
                jobs[index].status = .completed
                jobs[index].artifacts += 1
                log("agents · \(jobs[index].title) completed")
            }
        }
        if let queued = jobs.firstIndex(where: { $0.status == .queued }) {
            jobs[queued].status = .running
            jobs[queued].progress = 0.05
            log("agents · \(jobs[queued].title) started")
        }
        if jobs.allSatisfy({ $0.status.isTerminal }) {
            teamRunning = false
            jobTimer?.invalidate()
            jobTimer = nil
            log("agents · every job is terminal")
        }
    }

    // MARK: - Misc

    func log(_ line: String) {
        eventLog.append(line)
        if eventLog.count > 60 { eventLog.removeFirst(eventLog.count - 60) }
    }

    func toggleInspector() {
        inspectorVisible.toggle()
    }

    func togglePreview() {
        previewVisible.toggle()
    }

    func resetSettings() {
        defaultMode = .chat
        idleUnload = 15
        sendWithReturn = true
        themeMode = .inferno
    }
}
