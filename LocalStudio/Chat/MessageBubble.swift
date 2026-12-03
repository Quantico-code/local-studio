import Foundation
import LocalStudioCore
import SwiftUI

struct MessageBubble: View {
    @Environment(\.studioTheme) private var theme
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 6) {
                if !message.reasoning.isEmpty {
                    DisclosureGroup("Thinking") {
                        Text(message.reasoning)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textTertiary)
                }
                content
                if message.isStreaming {
                    ProgressView()
                        .controlSize(.mini)
                }
                if let usage = message.usage, usage.completionTokens > 0 {
                    HStack(spacing: 6) {
                        Text("\(usage.completionTokens) completion tokens")
                        if let seconds = usage.generationSeconds, seconds > 0 {
                            Text("·")
                            Text(String(format: "%.1f tok/s", Double(usage.completionTokens) / seconds))
                        }
                    }
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                }
            }
            .padding(.horizontal, 13)
            .padding(.vertical, 10)
            .background(
                message.role == .user ? theme.selectedBackground : theme.cardBackground,
                in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                    .strokeBorder(theme.hairline, lineWidth: 1)
            )
            if message.role == .assistant { Spacer(minLength: 40) }
        }
    }

    @ViewBuilder
    private var content: some View {
        if message.content.isEmpty {
            Text(message.isStreaming ? "…" : "No content")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textTertiary)
        } else if let attributed = try? AttributedString(markdown: message.content) {
            Text(attributed)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textPrimary)
                .textSelection(.enabled)
        } else {
            Text(message.content)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textPrimary)
                .textSelection(.enabled)
        }
    }
}
