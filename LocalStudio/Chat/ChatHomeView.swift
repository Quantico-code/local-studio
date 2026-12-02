import LocalStudioCore
import SwiftUI

struct ChatHomeView: View {
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(spacing: theme.spacing.lg) {
            Spacer(minLength: 40)

            VStack(spacing: theme.spacing.xs) {
                Text("What are we making?")
                    .font(theme.fonts.greeting)
                    .foregroundStyle(theme.textPrimary)
                Text("Everything runs on your Mac. Nothing leaves it unless you say so.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
            }

            VStack(spacing: theme.spacing.xs) {
                composerPreview
                Text("Chat arrives in M1 · llama.cpp")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            Spacer(minLength: 40)
        }
        .padding(.horizontal, theme.spacing.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }

    private var composerPreview: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            Text(ChatMode.chat.placeholder)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textTertiary)
                .frame(maxWidth: .infinity, minHeight: 46, alignment: .topLeading)

            HStack(spacing: 4) {
                ForEach(ChatMode.allCases) { mode in
                    HStack(spacing: 4) {
                        Image(systemName: mode.systemImage)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(Brand.accent(for: mode))
                        Text(mode.title)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(mode == .chat ? theme.textPrimary : theme.textTertiary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        mode == .chat ? theme.selectedBackground : Color.clear,
                        in: Capsule()
                    )
                }
                Spacer(minLength: 8)
                Text("Model library in M3")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(16)
        .frame(maxWidth: 680)
        .background(
            theme.cardBackground,
            in: RoundedRectangle(cornerRadius: theme.corners.composer, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.composer, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Composer preview. Chat is not available until milestone 1.")
    }
}
