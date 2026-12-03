import Foundation
import LocalStudioCore
import SwiftUI

struct SidebarView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @Binding var selection: WorkspacePage

    private var history: ChatHistoryStore { environment.chat.history }
    private var searchBinding: Binding<String> {
        Binding(
            get: { history.searchText },
            set: { value in history.setSearch(value) }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            newChatButton
            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.lg) {
                    navigationSection
                    emptySection("Projects", note: "Folders of chats with their own instructions and defaults.")
                    emptySection("Pinned", note: "Pinned chats stay at the top.")
                    recentSection
                }
                .padding(.horizontal, 10)
                .padding(.bottom, theme.spacing.md)
            }
            .scrollIndicators(.hidden)
            footer
        }
        .background(theme.sidebarBackground)
    }

    private var newChatButton: some View {
        Button {
            Task {
                await environment.chat.newChat()
                history.setSearch("")
                selection = .chat
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 12, weight: .semibold))
                Text("New chat")
                    .font(theme.fonts.bodyMedium)
                Spacer(minLength: 0)
            }
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                theme.cardBackground,
                in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(10)
        .help("Start a new chat")
        .accessibilityLabel("New chat")
    }

    private var navigationSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            sectionLabel("Library")
            ForEach(WorkspacePage.navigation) { page in
                SidebarRow(
                    title: page.title,
                    systemImage: page.systemImage,
                    isSelected: selection == page
                ) {
                    selection = page
                }
            }
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(theme.textTertiary)
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
    }

    private func emptySection(_ title: String, note: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            sectionLabel(title)
            Text(note)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .padding(.horizontal, 10)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            sectionLabel("Recent")
            TextField("Search chats", text: searchBinding)
                .textFieldStyle(.roundedBorder)
                .controlSize(.small)
                .padding(.horizontal, 10)
            if history.isLoading {
                ProgressView()
                    .controlSize(.mini)
                    .padding(.horizontal, 10)
            }
            if history.recentChats.isEmpty {
                Text(history.searchText.isEmpty
                     ? "Your chats will appear here once you start one."
                     : "No matching chats.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 10)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(history.recentChats) { chat in
                    recentRow(chat)
                }
            }
            if let error = history.error {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
                    .padding(.horizontal, 10)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func recentRow(_ chat: ChatRecord) -> some View {
        Button {
            Task {
                await environment.chat.openChat(id: chat.id)
                selection = .chat
            }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(chat.title)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(chat.updatedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                environment.chat.currentChatID == chat.id ? theme.selectedBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .contextMenu {
            Button("Delete chat", role: .destructive) {
                Task { await environment.chat.deleteChat(id: chat.id) }
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Divider()
            HStack(spacing: 6) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 6, height: 6)
                Text(statusText)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
                    .help(statusHelp)
                Spacer(minLength: 4)
                SettingsLink {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12))
                }
                .foregroundStyle(theme.textSecondary)
                .help("Settings (⌘,)")
                Button {
                    selection = .debug
                } label: {
                    Image(systemName: "ladybug")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textSecondary)
                .help("Hardware and startup diagnostics")
            }
            HStack(spacing: 4) {
                Text(environment.engines.installState.isFound ? "llama.cpp detected" : "No engine detected")
                Spacer(minLength: 4)
                Text("v\(AppIdentity.version)")
            }
            .font(theme.fonts.caption)
            .foregroundStyle(theme.textTertiary)
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(theme.sidebarBackground)
    }

    private var statusColor: Color {
        switch environment.startup {
        case .ready: return theme.positive
        case .preparing: return theme.warning
        case .failed: return theme.critical
        case .idle: return theme.textTertiary
        }
    }

    private var statusText: String {
        switch environment.startup {
        case .ready: return "Ready"
        case .preparing: return "Preparing…"
        case .failed: return "Startup failed"
        case .idle: return "Starting…"
        }
    }

    private var statusHelp: String {
        switch environment.startup {
        case .failed(let message): return message
        case .ready: return "Storage and hardware scan are ready"
        case .preparing: return "Preparing storage and scanning this Mac"
        case .idle: return "Starting up"
        }
    }
}
