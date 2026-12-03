import LocalStudioCore
import SwiftUI

/// Settings → Appearance. The theme is a menu of complete palettes, each shown
/// with a live preview drawn from the same tokens the app uses.
struct AppearanceSettingsView: View {
    @Bindable var store: SettingsStore
    @Environment(\.colorScheme) private var systemScheme

    private var selection: ThemeMode { store.values.appearance.theme }
    private var theme: Theme { Theme.resolve(mode: selection, system: systemScheme) }

    var body: some View {
        Form {
            Section("Theme") {
                HStack(spacing: 12) {
                    ThemeSwatch(theme: theme)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(selection.title)
                            .font(.system(size: 13, weight: .medium))
                        Text(selection.subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    themeMenu
                }

                ThemePreview(theme: theme)
                    .frame(height: 104)
                    .accessibilityLabel("\(selection.title) theme preview")
            }

            Section {
                Text("A theme swaps surfaces, text, accents and corner radii together: chat, inspector, models, agents and settings all read the same tokens. Liquid Glass, motion and text size arrive with M6.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var themeMenu: some View {
        Menu {
            ForEach(ThemeMode.allCases) { mode in
                Button {
                    store.values.appearance.theme = mode
                } label: {
                    if mode == selection {
                        Label(mode.title, systemImage: "checkmark")
                    } else {
                        Text(mode.title)
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text("Change")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityLabel("Choose theme")
    }
}

/// The palette at a glance: window, sidebar and accent.
private struct ThemeSwatch: View {
    let theme: Theme

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(theme.sidebarBackground)
                .frame(width: 11)
            Rectangle()
                .fill(theme.background)
        }
        .frame(width: 34, height: 26)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(alignment: .bottomTrailing) {
            Circle()
                .fill(theme.accent)
                .frame(width: 8, height: 8)
                .padding(3)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }
}

/// A miniature chat window: sidebar rows, a user bubble, an assistant card and a
/// composer with the accent send mark. Proportions follow ChatView and the
/// message bubble, scaled to fit; it is a preview, not a running chat.
private struct ThemePreview: View {
    let theme: Theme

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 7) {
                navRow(width: 40, selected: true)
                navRow(width: 34, selected: false)
                navRow(width: 44, selected: false)
                Spacer(minLength: 0)
            }
            .padding(9)
            .frame(width: 82, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(theme.sidebarBackground)

            VStack(alignment: .leading, spacing: 6) {
                bubble(width: 96, fill: theme.selectedBackground, trailing: true)
                bubble(width: 142, fill: theme.cardBackground, trailing: false)
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        .fill(theme.fieldBackground)
                        .frame(height: 20)
                    Circle()
                        .fill(theme.accent)
                        .frame(width: 10, height: 10)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(theme.background)
        }
        .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }

    private func navRow(width: CGFloat, selected: Bool) -> some View {
        Capsule()
            .fill(selected ? theme.textSecondary : theme.textTertiary)
            .frame(width: width, height: 5)
            .padding(.vertical, 3)
            .padding(.horizontal, 5)
            .background(selected ? theme.selectedBackground : Color.clear, in: Capsule())
    }

    private func bubble(width: CGFloat, fill: Color, trailing: Bool) -> some View {
        HStack(spacing: 0) {
            if trailing { Spacer(minLength: 0) }
            VStack(alignment: .leading, spacing: 4) {
                Capsule()
                    .fill(theme.textPrimary.opacity(0.75))
                    .frame(width: width - 16, height: 4)
                Capsule()
                    .fill(theme.textTertiary)
                    .frame(width: (width - 16) * 0.6, height: 4)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .background(fill, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )
            if !trailing { Spacer(minLength: 0) }
        }
    }
}
