import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var store: PreviewStore
    @ObservedObject private var harness = HarnessStore.shared
    @Environment(\.studioTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Reported by ComposerField from its laid-out text: the box grows with the
    /// draft, stops at the cap, and scrolls past it.
    @State private var composerHeight = ComposerMetrics.minTextHeight

    private let models = [
        "Rune 2",
        "Rune 1",
        "Paragraph-Novel"
    ]
    /// One reading measure shared by the header, transcript and composer.
    private let contentWidth: CGFloat = 760

    var body: some View {
        VStack(spacing: 0) {
            header
            messageArea
            composer
        }
        .background(theme.contentBackground)
        .onAppear { harness.start() }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 14) {
            Text(store.currentTitle)
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
            Spacer(minLength: 12)
            harnessMenu
            modelMenu
            Button {
                store.newChat()
            } label: {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.textSecondary)
                    .frame(width: 26, height: 26)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("New chat")
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .frame(maxWidth: contentWidth)
        .frame(maxWidth: .infinity)
    }

    private var harnessMenu: some View {
        Menu {
            ForEach(HarnessPreset.all) { preset in
                Button {
                    harness.select(preset.id)
                } label: {
                    if harness.activeID == preset.id {
                        Label(preset.name, systemImage: "checkmark")
                    } else {
                        Text(preset.name)
                    }
                }
            }
            Divider()
            Button("Offline sample") { harness.select("sample") }
            Button("Manage harnesses…") { store.page = .engines }
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(harness.isSample ? theme.warning : (harness.activeReady ? theme.positive : theme.critical))
                    .frame(width: 6, height: 6)
                Text(harness.isSample ? "Sample" : harness.activeName)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.textTertiary)
            }
            .font(theme.fonts.captionMedium)
            .foregroundStyle(theme.textSecondary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    private var modelMenu: some View {
        Menu {
            if harness.isSample {
                ForEach(models, id: \.self) { name in
                    Button {
                        store.modelName = name
                        store.modelFile = "\(name).gguf"
                    } label: {
                        if store.modelName == name {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                }
            } else if harness.activeID == "ollama" && !harness.ollamaModels.isEmpty {
                ForEach(harness.ollamaModels) { installed in
                    Button {
                        harness.selectModel(installed.name, harnessID: "ollama")
                        store.modelName = installed.name
                    } label: {
                        if harness.activeModel == installed.name {
                            Label(installed.name, systemImage: "checkmark")
                        } else {
                            Text(installed.name)
                        }
                    }
                }
            } else if harness.activeID == "deepseek" {
                ForEach(["deepseek-flash", "deepseek-v4-pro"], id: \.self) { name in
                    Button {
                        harness.selectModel(name, harnessID: "deepseek")
                    } label: {
                        if harness.activeModel == name {
                            Label(name, systemImage: "checkmark")
                        } else {
                            Text(name)
                        }
                    }
                }
            } else {
                Button(harness.activeModel) {}
                    .disabled(true)
            }
            Divider()
            Button("Open Model Shop…") { store.page = .models }
            Button("Harness settings…") { store.page = .engines }
        } label: {
            HStack(spacing: 5) {
                Text(harness.isSample ? store.modelName : harness.activeModel)
                    .lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundStyle(theme.textTertiary)
            }
            .font(theme.fonts.captionMedium)
            .foregroundStyle(theme.textSecondary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    // MARK: - Transcript and empty state

    private var messageArea: some View {
        Group {
            if store.messages.isEmpty {
                emptyState
            } else {
                transcript
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var transcript: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(store.messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                            .transition(
                                .offset(y: 8 + 6 * theme.character.energy)
                                    .combined(with: .opacity)
                            )
                    }
                    if store.isStreaming {
                        HStack(spacing: 8) {
                            ProgressView()
                                .controlSize(.small)
                            Text(store.phase.title)
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                        }
                        .padding(.leading, 2)
                        .id("phase")
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .frame(maxWidth: contentWidth, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .onChange(of: store.messages.count) { _ in scrollToBottom(proxy) }
            .onChange(of: store.messages.last?.content ?? "") { _ in scrollToBottom(proxy) }
            .onChange(of: store.isStreaming) { _ in scrollToBottom(proxy) }
        }
        .animation(theme.entranceAnimation(reduceMotion: reduceMotion), value: store.messages.count)
    }

    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        withAnimation(theme.motion.animation(theme.motion.snappy, reduceMotion: reduceMotion)) {
            if store.isStreaming {
                proxy.scrollTo("phase", anchor: .bottom)
            } else if let id = store.messages.last?.id {
                proxy.scrollTo(id, anchor: .bottom)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 26) {
            VStack(spacing: 8) {
                Text("What are we making?")
                    .font(theme.fonts.greeting)
                    .foregroundStyle(theme.textPrimary)
                Text("Chat with a local model. Nothing leaves this Mac.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
            }

            HStack(spacing: 10) {
                promptChip("Explain this error")
                promptChip("Draft a README")
                promptChip("Plan a small app")
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func promptChip(_ text: String) -> some View {
        Button {
            store.draft = text
        } label: {
            Text(text)
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(theme.cardBackground, in: Capsule())
                .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Composer

    private var composer: some View {
        VStack(alignment: .leading, spacing: 0) {
            ZStack(alignment: .topLeading) {
                if store.draft.isEmpty {
                    Text(store.selectedMode.placeholder)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textTertiary)
                        .padding(ComposerMetrics.placeholderPadding)
                        .allowsHitTesting(false)
                }
                ComposerField(text: $store.draft, height: $composerHeight, theme: theme)
                    .frame(height: composerHeight)
            }
            .padding(ComposerMetrics.outerPadding)

            HStack(spacing: 2) {
                ForEach(ChatMode.allCases) { mode in
                    modePill(mode)
                }
                Spacer(minLength: 8)
                if store.isStreaming {
                    Button("Stop") { store.stop() }
                        .buttonStyle(.plain)
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.critical)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                } else {
                    Button {
                        store.send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 24))
                            .foregroundStyle(store.canSend ? theme.accent : theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .disabled(!store.canSend)
                    .keyboardShortcut(.return, modifiers: [.command])
                    .help("Send (⌘↩)")
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 8)
        }
        .background(theme.fieldBackground)
        .clipShape(RoundedRectangle(cornerRadius: theme.corners.composer, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.composer, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .padding(.top, 10)
        .padding(.bottom, 18)
        .frame(maxWidth: contentWidth)
        .frame(maxWidth: .infinity)
    }

    private func modePill(_ mode: ChatMode) -> some View {
        let selected = mode == store.selectedMode
        return Button {
            store.selectedMode = mode
        } label: {
            HStack(spacing: 5) {
                Image(systemName: mode.systemImage)
                    .font(.system(size: 10, weight: .medium))
                Text(mode.title)
                    .font(theme.fonts.captionMedium)
            }
            .foregroundStyle(selected ? theme.textPrimary : theme.textTertiary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(selected ? theme.selectedBackground : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .help(mode == .chat ? "Chat mode" : "\(mode.title) arrives with agent modes in M7")
    }
}
