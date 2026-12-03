import AppKit
import LocalStudioCore
import SwiftUI
import UniformTypeIdentifiers
struct ChatView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(theme.hairline)
            messageArea
            if let message = chatError {
                errorStrip(message)
            }
            Divider().overlay(theme.hairline)
            composer
        }
        .background(theme.background)
        .onAppear {
            environment.chat.ensureSelection()
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(environment.chat.currentChat?.title ?? "Chat")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(engineLine)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            modelMenu
            Button {
                Task { await environment.chat.newChat() }
            } label: {
                Image(systemName: "square.and.pencil")
            }
            .buttonStyle(.borderless)
            .help("New chat")
            .accessibilityLabel("New chat")
        }
        .padding(.horizontal, theme.spacing.lg)
        .padding(.vertical, theme.spacing.md)
    }

    private var engineLine: String {
        if environment.engines.installState.isFound {
            if let session = environment.engines.session {
                return "llama.cpp · \(session.baseURL.host ?? "127.0.0.1")"
            }
            return "llama.cpp detected · starts on first message"
        }
        return "llama.cpp not detected · add a GGUF and choose the binary in Engines"
    }

    @ViewBuilder
    private var modelMenu: some View {
        let chat = environment.chat
        if chat.availableModels.isEmpty {
            Button("Add model") { chooseModel() }
                .buttonStyle(.bordered)
        } else {
            Menu {
                ForEach(chat.availableModels) { model in
                    Button {
                        Task { await chat.updateCurrentModel(model.id) }
                    } label: {
                        if chat.selectedModel?.id == model.id {
                            Label(model.displayName, systemImage: "checkmark")
                        } else {
                            Text(model.displayName)
                        }
                    }
                }
                Divider()
                Button("Add GGUF…") { chooseModel() }
            } label: {
                HStack(spacing: 5) {
                    Text(chat.selectedModel?.displayName ?? "Choose model")
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                }
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
        }
    }

    private var messageArea: some View {
        let chat = environment.chat
        return ScrollViewReader { proxy in
            ScrollView {
                if chat.messages.isEmpty {
                    emptyState
                } else {
                    LazyVStack(alignment: .leading, spacing: theme.spacing.lg) {
                        ForEach(chat.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                        }
                        if chat.isStreaming {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                Text(chat.phase.title)
                                    .font(theme.fonts.caption)
                                    .foregroundStyle(theme.textTertiary)
                            }
                            .padding(.leading, 4)
                            .id("phase")
                        }
                    }
                    .padding(theme.spacing.lg)
                    .frame(maxWidth: 820, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .scrollIndicators(.hidden)
            .onChange(of: chat.messages.count) {
                scrollToBottom(proxy)
            }
            .onChange(of: chat.messages.last?.content ?? "") {
                scrollToBottom(proxy)
            }
            .onChange(of: chat.isStreaming) {
                scrollToBottom(proxy)
            }
            .onChange(of: chat.currentChatID) {
                scrollToBottom(proxy)
            }
        }
        .background {
            AmbientBackdrop(theme: theme)
        }
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(theme.motion.animation(theme.motion.snappy, reduceMotion: false)) {
            if environment.chat.isStreaming {
                proxy.scrollTo("phase", anchor: .bottom)
            } else if let id = environment.chat.messages.last?.id {
                proxy.scrollTo(id, anchor: .bottom)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: theme.spacing.md) {
            Spacer(minLength: 40)
            VStack(spacing: theme.spacing.xs) {
                Text("What are we making?")
                    .font(theme.fonts.greeting)
                    .foregroundStyle(theme.textPrimary)
                Text("Everything runs on your Mac. Nothing leaves it unless you say so.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
            }

            if environment.chat.availableModels.isEmpty {
                modelOnboarding
            } else if !environment.engines.installState.isFound {
                engineOnboarding
            }
            Spacer(minLength: 40)
        }
        .padding(.horizontal, theme.spacing.xl)
        .frame(maxWidth: .infinity, minHeight: 360)
    }

    private var modelOnboarding: some View {
        VStack(spacing: theme.spacing.sm) {
            Image(systemName: "cube.box")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(theme.textTertiary)
            Text("Add a GGUF to start")
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Local Studio does not bundle weights. Point it at a GGUF you already have; the file stays where it is.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)
            Button("Add GGUF…") { chooseModel() }
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
        }
        .padding(theme.spacing.lg)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }

    private var engineOnboarding: some View {
        VStack(spacing: theme.spacing.sm) {
            Image(systemName: "power")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(theme.textTertiary)
            Text("llama.cpp is not detected")
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Install llama.cpp, or choose an existing llama-server binary in Engines. The app never downloads a runtime silently.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 440)
            Text("Open Engines in the sidebar after installing it, or use Add model to point at a GGUF first.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            Link("Get llama.cpp", destination: URL(string: "https://github.com/ggml-org/llama.cpp/releases/latest")!)
                .buttonStyle(.borderedProminent)
                .tint(theme.accent)
        }
        .padding(theme.spacing.lg)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }

    private var composer: some View {
        let chat = environment.chat
        return VStack(alignment: .leading, spacing: theme.spacing.sm) {
            ZStack(alignment: .topLeading) {
                if chat.draft.isEmpty {
                    Text("Message \(chat.selectedModel?.displayName ?? "a local model")")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textTertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 8)
                        .allowsHitTesting(false)
                }
                TextEditor(
                    text: Binding(
                        get: { chat.draft },
                        set: { chat.draft = $0 }
                    )
                )
                .font(theme.fonts.body)
                .foregroundStyle(theme.textPrimary)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 44, maxHeight: 130)
                .fixedSize(horizontal: false, vertical: true)
            }
            .padding(8)
            .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))

            HStack(spacing: 6) {
                ForEach(ChatMode.allCases) { mode in
                    modePill(mode)
                }
                Spacer(minLength: 8)
                Text("⌘↩ to send")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                if chat.isStreaming {
                    Button("Stop") { chat.stop() }
                        .buttonStyle(.bordered)
                        .tint(theme.critical)
                } else if chat.isSaving {
                    ProgressView()
                        .controlSize(.small)
                        .help("Saving the reply")
                } else {
                    Button {
                        chat.send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 22))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(chat.canSend ? theme.accent : theme.textTertiary)
                    .disabled(!chat.canSend)
                    .keyboardShortcut(.return, modifiers: [.command])
                    .help("Send")
                }
            }
        }
        .padding(theme.spacing.lg)
        .frame(maxWidth: 820)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(theme.background)
    }

    private func modePill(_ mode: ChatMode) -> some View {
        let selected = mode == .chat
        return HStack(spacing: 4) {
            Image(systemName: mode.systemImage)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(Brand.accent(for: mode))
            Text(mode.title)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(selected ? theme.textPrimary : theme.textTertiary)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(selected ? theme.selectedBackground : Color.clear, in: Capsule())
        .help(mode == .chat ? "Chat mode" : "\(mode.title) arrives with agent modes in M7")
        .accessibilityElement(children: .combine)
    }

    /// A generation or storage error stays visible next to the composer even after
    /// the message list has content, where the empty state can no longer show it.
    /// A generation error. Storage errors are surfaced in the sidebar, next to Recent.
    private var chatError: String? {
        environment.chat.error
    }

    private func errorStrip(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11))
                .foregroundStyle(theme.critical)
            Text(message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .textSelection(.enabled)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, theme.spacing.lg)
        .padding(.vertical, theme.spacing.xs)
        .frame(maxWidth: 820, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(theme.cardBackground)
    }

    private func chooseModel() {
        let panel = NSOpenPanel()
        panel.title = "Add a GGUF model"
        panel.prompt = "Add"
        panel.allowedContentTypes = [UTType(filenameExtension: "gguf") ?? .data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        if let model = environment.library.add(url: url) {
            Task { await environment.chat.updateCurrentModel(model.id) }
        }
    }
}
