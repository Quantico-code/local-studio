import LocalStudioCore
import SwiftUI

struct SidebarView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme
    @Binding var selection: WorkspacePage

    var body: some View {
        VStack(spacing: 0) {
            newChatButton
            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.lg) {
                    navigationSection
                    emptySection("Projects", note: "Folders of chats with their own instructions and defaults.")
                    emptySection("Pinned", note: "Pinned chats stay at the top.")
                    emptySection("Recent", note: "Your chats will appear here once you start one.")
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
        HStack(spacing: 8) {
            Image(systemName: "square.and.pencil")
                .font(.system(size: 12, weight: .semibold))
            Text("New chat")
                .font(theme.fonts.bodyMedium)
            Spacer(minLength: 0)
            Text("M1")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .foregroundStyle(theme.textTertiary)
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
        .padding(10)
        .help("New chats arrive with the first local engine in M1")
        .accessibilityElement(children: .combine)
        .accessibilityLabel("New chat, available in milestone 1")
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
                Text("Engine detection in M1")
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
