import SwiftUI

struct ChatView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Reported by ComposerField from its laid-out text: the box grows with the
    /// draft, stops at the cap, and scrolls past it.
    @State private var composerHeight = ComposerMetrics.minTextHeight

    private let models = [
        "Qwen3.8-Flash-Next",
        "Llama 3.3 8B Instruct",
        "Mistral Small 4"
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(theme.hairline)
            messageArea
            Divider().overlay(theme.hairline)
            composer
        }
        .background(theme.contentBackground)
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(store.currentTitle)
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(store.engineDetected
                     ? "llama.cpp · 127.0.0.1 · preview data"
                     : "llama.cpp not detected · add a GGUF and choose the binary")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            modelMenu
            Button {
                store.newChat()
            } label: {
                Image(systemName: "square.and.pencil")
            }
            .buttonStyle(.borderless)
            .help("New chat")
        }
        .padding(.horizontal, theme.spacing.lg)
        .padding(.vertical, theme.spacing.md)
    }

    private var modelMenu: some View {
        Menu {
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
            Divider()
            Button("Manage models…") { store.page = .models }
        } label: {
            HStack(spacing: 5) {
                Text(store.modelName)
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

    private var messageArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                if store.messages.isEmpty {
                    emptyState
                } else {
                    LazyVStack(alignment: .leading, spacing: theme.spacing.lg) {
                        ForEach(store.messages) { message in
                            MessageBubble(message: message)
                                .id(message.id)
                                .transition(
                                    .offset(y: 10 + 8 * theme.character.energy)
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
                            .padding(.leading, 4)
                            .id("phase")
                        }
                    }
                    .padding(theme.spacing.lg)
                    .frame(maxWidth: 820, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .onChange(of: store.messages.count) { _ in scrollToBottom(proxy) }
            .onChange(of: store.messages.last?.content ?? "") { _ in scrollToBottom(proxy) }
            .onChange(of: store.isStreaming) { _ in scrollToBottom(proxy) }
        }
        .background {
            AmbientBackdrop(theme: theme)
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
        VStack(spacing: theme.spacing.md) {
            Spacer(minLength: 28)
            VStack(spacing: theme.spacing.xs) {
                Text("What are we making?")
                    .font(theme.fonts.greeting)
                    .foregroundStyle(theme.textPrimary)
                Text("Everything runs on your Mac. Nothing leaves it unless you say so.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
            }

            HStack(spacing: 8) {
                promptChip("Sketch a cold-light title screen")
                promptChip("Review the agent handoff")
                promptChip("Does 2.75 bpw fit in 56 GB?")
            }

            themeCard
            Spacer(minLength: 28)
        }
        .padding(.horizontal, theme.spacing.xl)
        .frame(maxWidth: .infinity, minHeight: 380)
    }

    private func promptChip(_ text: String) -> some View {
        Button {
            store.draft = text
        } label: {
            Text(text)
                .font(theme.fonts.captionMedium)
                .foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(
                    theme.cardBackground,
                    in: Capsule()
                )
                .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    private var themeCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "paintpalette.fill")
                .font(.system(size: 15))
                .foregroundStyle(theme.accent)
                .shadow(color: theme.chromeGlow, radius: 8)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.themeMode.title) · \(store.theme.isLit ? "lit" : "still") palette")
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                Text(store.themeMode.subtitle)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer(minLength: 8)
            Text("⌘T for the theme menu")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .padding(10)
        .frame(maxWidth: 440)
        .background(
            theme.cardBackground.opacity(0.75),
            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.cardBorder, lineWidth: 1)
        )
    }

    private var composer: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            ZStack(alignment: .topLeading) {
                if store.draft.isEmpty {
                    Text("Message \(store.modelName)")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textTertiary)
                        .padding(ComposerMetrics.placeholderPadding)
                        .allowsHitTesting(false)
                }
                ComposerField(text: $store.draft, height: $composerHeight, theme: theme)
                    .frame(height: composerHeight)
            }
            .padding(ComposerMetrics.outerPadding)
            .background(theme.fieldBackground.opacity(0.85))
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.cardBorder, lineWidth: 1)
            )
            .shadow(color: theme.chromeGlow, radius: 12)

            HStack(spacing: 6) {
                ForEach(ChatMode.allCases) { mode in
                    modePill(mode)
                }
                Spacer(minLength: 8)
                Text("⌘↩ to send")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                if store.isStreaming {
                    Button("Stop") { store.stop() }
                        .buttonStyle(.bordered)
                        .tint(theme.critical)
                } else {
                    Button {
                        store.send()
                    } label: {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 22))
                            .shadow(color: theme.chromeGlow, radius: 8)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(store.canSend ? theme.accent : theme.textTertiary)
                    .disabled(!store.canSend)
                    .keyboardShortcut(.return, modifiers: [.command])
                    .help("Send")
                }
            }
        }
        .padding(theme.spacing.lg)
        .frame(maxWidth: 820)
        .frame(maxWidth: .infinity, alignment: .center)
        .background(theme.background.opacity(0.55))
    }

    private func modePill(_ mode: ChatMode) -> some View {
        let selected = mode == store.selectedMode
        return Button {
            store.selectedMode = mode
        } label: {
            HStack(spacing: 4) {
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
        }
        .buttonStyle(.plain)
        .help(mode == .chat ? "Chat mode" : "\(mode.title) arrives with agent modes in M7")
    }
}
