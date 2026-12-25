import AppKit
import SwiftUI

struct SidebarView: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var telemetry: TelemetryStore
    @ObservedObject private var harness = HarnessStore.shared
    @Environment(\.studioTheme) private var theme
    @State private var search = ""

    private var recent: [DemoChat] {
        guard !search.isEmpty else { return store.chats }
        return store.chats.filter { $0.title.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        VStack(spacing: 0) {
            brandHeader
            newChatButton
            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.lg) {
                    navigationSection
                    SidebarTelemetry()
                    emptySection("Projects", note: "Folders of chats with their own instructions and defaults.")
                    emptySection("Pinned", note: "Pinned chats stay at the top.")
                    recentSection
                }
                .padding(.horizontal, 10)
                .padding(.bottom, theme.spacing.md)
            }
            footer
        }
        .background(theme.sidebarBackground.opacity(theme.isLit ? 0.90 : 1))
        .onAppear {
            telemetry.start()
            harness.start()
        }
    }

    private var brandIcon: NSImage? {
        guard let url = Bundle.main.url(forResource: "QuantiLogo", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }

    private var brandHeader: some View {
        HStack(spacing: 8) {
            Group {
                if let icon = brandIcon {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                } else {
                    Image(systemName: "circle.hexagongrid.fill")
                        .resizable()
                        .foregroundStyle(Brand.gradient)
                }
            }
            .frame(width: 24, height: 24)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 0) {
                Text("Quanti AI")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Text("LOCAL MODEL STUDIO")
                    .font(.system(size: 7, weight: .semibold))
                    .tracking(0.9)
                    .foregroundStyle(theme.textTertiary)
            }
            Spacer(minLength: 4)
            Text(harness.isSample ? "sample" : harness.activeReady ? "connected" : "offline")
                .font(.system(size: 8, weight: .medium))
                .foregroundStyle(harness.isSample ? theme.warning : theme.positive)
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(
                    (harness.isSample ? theme.warning : theme.positive).opacity(0.12),
                    in: Capsule()
                )
        }
        .padding(.horizontal, 12)
        .padding(.top, 10)
        .padding(.bottom, 2)
    }

    private var newChatButton: some View {
        Button {
            store.newChat()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.and.pencil")
                    .font(.system(size: 12, weight: .semibold))
                Text("New chat")
                    .font(theme.fonts.bodyMedium)
                Spacer(minLength: 0)
                Text("⌘N")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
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
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(10)
        .help("Start a new chat")
    }

    private var navigationSection: some View {
        VStack(alignment: .leading, spacing: 2) {
            sectionLabel("Library")
            ForEach(WorkspacePage.navigation) { page in
                SidebarRow(
                    title: page.title,
                    systemImage: page.systemImage,
                    isSelected: store.page == page
                ) {
                    withAnimation(theme.motion.standard) {
                        store.page = page
                    }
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
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 10))
                    .foregroundStyle(theme.textTertiary)
                TextField("Search chats", text: $search)
                    .textFieldStyle(.plain)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textPrimary)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(
                theme.fieldBackground,
                in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )
            .padding(.horizontal, 10)
            .padding(.bottom, 4)

            if recent.isEmpty {
                Text(search.isEmpty ? "Your chats will appear here once you start one." : "No matching chats.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 10)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(recent) { chat in
                    recentRow(chat)
                }
            }
        }
    }

    private func recentRow(_ chat: DemoChat) -> some View {
        Button {
            store.openChat(chat)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(chat.title)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                Text(chat.updated.formatted(date: .abbreviated, time: .shortened))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                store.currentChatID == chat.id ? theme.selectedBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
    }

    private var footer: some View {
        VStack(spacing: 8) {
            Divider().overlay(theme.hairline)
            HStack(spacing: 6) {
                Circle()
                    .fill(theme.positive)
                    .frame(width: 6, height: 6)
                    .shadow(color: theme.positive.opacity(0.9), radius: 4)
                Text(store.isStreaming ? ChatPhase.write.title : "Ready")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textSecondary)
                .help("Settings (⌘,)")
                Button {
                    store.page = .debug
                } label: {
                    Image(systemName: "ladybug")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(theme.textSecondary)
                .help("Hardware and startup diagnostics")
            }
            HStack(spacing: 4) {
                Text(harness.footerStatus)
                Spacer(minLength: 4)
                Text("v1.0")
            }
            .font(theme.fonts.caption)
            .foregroundStyle(theme.textTertiary)
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(theme.sidebarBackground.opacity(theme.isLit ? 0.90 : 1))
    }

    private func openSettings() {
        if NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil) { return }
        NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
    }
}
