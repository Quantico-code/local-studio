import SwiftUI

struct MessageBubble: View {
    @Environment(\.studioTheme) private var theme
    let message: DemoMessage

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if message.role == .user { Spacer(minLength: 48) }
            VStack(alignment: .leading, spacing: 8) {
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
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.mini)
                        Text("streaming")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                } else if message.tokens > 0 {
                    HStack(spacing: 6) {
                        Text("\(message.tokens) completion tokens\(message.tokensEstimated ? " est." : "")")
                        Text("·")
                        Text(String(format: "%.1f tok/s", Double(message.tokens) / max(0.1, message.seconds))
                             + (message.tokensEstimated ? " est." : ""))
                    }
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                }
            }
            .padding(.horizontal, message.role == .user ? 14 : 0)
            .padding(.vertical, message.role == .user ? 10 : 0)
            .background(
                message.role == .user ? theme.selectedBackground : Color.clear,
                in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
            )
            if message.role == .assistant { Spacer(minLength: 48) }
        }
    }

    @ViewBuilder
    private var content: some View {
        if message.content.isEmpty {
            Text(message.isStreaming ? "…" : "No content")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textTertiary)
        } else {
            MarkdownText(markdown: message.content)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
