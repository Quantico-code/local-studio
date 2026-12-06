import SwiftUI

/// Appearance: the same theme menu as the app, grouped into still and animated
/// looks. The 104-pt preview uses the real ambient renderer, so an animated theme
/// moves here exactly as it does behind chat.
struct AppearanceSettings: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.colorScheme) private var systemScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var selection: ThemeMode { store.themeMode }
    private var theme: Theme { Theme.resolve(mode: selection, system: systemScheme) }

    var body: some View {
        VStack(alignment: .leading, spacing: theme.spacing.md) {
            HStack(spacing: 12) {
                ThemeSwatch(theme: theme)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(selection.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                        if selection.isAnimated {
                            Text("ANIMATED")
                                .font(.system(size: 8, weight: .semibold))
                                .tracking(0.6)
                                .foregroundStyle(theme.accent)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(theme.selectedBackground, in: Capsule())
                        }
                    }
                    Text(selection.subtitle)
                        .font(.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                Spacer(minLength: 12)
                themeMenu
            }

            ThemePreview(theme: theme)
                .frame(height: 104)
                .accessibilityLabel("\(selection.title) theme preview")

            if theme.isLit {
                characterCard
            }

            Text("Animated themes draw a slow backdrop behind chat and the shell, and freeze when Reduce Motion is on. The preview shell mirrors the app's theme tokens; the full app applies the same colours and motion to its own views.")
                .font(.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(18)
        .background(theme.contentBackground)
    }

    private var themeMenu: some View {
        Menu {
            Section("Still") {
                ForEach(ThemeMode.allCases.filter { !$0.isAnimated }) { mode in
                    themeButton(mode)
                }
            }
            Section("Animated") {
                ForEach(ThemeMode.allCases.filter(\.isAnimated)) { mode in
                    themeButton(mode)
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text("Change")
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 9, weight: .semibold))
            }
            .foregroundStyle(theme.textSecondary)
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .accessibilityLabel("Choose theme")
    }

    private func themeButton(_ mode: ThemeMode) -> some View {
        Button {
            withAnimation(theme.motion.standard) { store.themeMode = mode }
        } label: {
            if mode == selection {
                Label(mode.title, systemImage: "checkmark")
            } else {
                Text(mode.title)
            }
        }
    }

    private var characterCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "waveform.path")
                .font(.system(size: 14))
                .foregroundStyle(theme.accent)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(theme.character.chrome.rawValue.capitalized) chrome")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(theme.textPrimary)
                Text(characterLine)
                    .font(.caption)
                    .foregroundStyle(theme.textSecondary)
            }
            Spacer(minLength: 8)
            Text(reduceMotion ? "Reduce Motion: frozen" : "24 Hz backdrop")
                .font(.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .padding(10)
        .background(theme.cardBackground.opacity(0.8), in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    private var characterLine: String {
        let tempo = theme.character.tempo
        let pace = tempo < 0.9 ? "slower" : (tempo > 1.05 ? "quicker" : "steady")
        let energy = Int((theme.character.energy * 100).rounded())
        return "\(pace) motion · \(energy)% travel · lighting \(theme.character.chrome.rawValue) borders"
    }
}

private struct ThemeSwatch: View {
    let theme: Theme

    var body: some View {
        HStack(spacing: 0) {
            Rectangle().fill(theme.sidebarBackground).frame(width: 11)
            Rectangle().fill(theme.background)
        }
        .frame(width: 34, height: 26)
        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(alignment: .bottomTrailing) {
            Circle()
                .fill(theme.accent)
                .frame(width: 8, height: 8)
                .shadow(color: theme.ambient.isAnimated ? theme.ambient.glow.opacity(0.9) : .clear, radius: 4)
                .padding(3)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }
}

/// A miniature chat window: sidebar rows, a user bubble, an assistant card and a
/// composer. The chat pane is the real ambient layer.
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

            ZStack(alignment: .topLeading) {
                AmbientBackdrop(theme: theme, intensity: 0.75)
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
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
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
