import SwiftUI

/// "All of Hugging Face": live search results, suggestion chips, and honest
/// empty and error states.
struct ShopSearchShelf: View {
    let query: String
    let results: [HFSearchResult]
    let searching: Bool
    let error: String?
    let suggestions: [String]
    let onSuggest: (String) -> Void
    let onRetry: () -> Void
    let onOpen: (HFSearchResult) -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ShopSectionHeader(
                title: "All of Hugging Face",
                subtitle: "Repositories matching “\(query)”, most downloaded first. Open Files to choose any quant or snapshot.",
                trailing: searching ? "Searching…" : "\(results.count) results"
            )
            HStack(spacing: 5) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        onSuggest(suggestion)
                    } label: {
                        Text(suggestion)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(theme.textSecondary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(theme.cardBackground, in: Capsule())
                            .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
            if let error {
                errorCard(error)
            } else if results.isEmpty && !searching {
                VStack(alignment: .leading, spacing: 5) {
                    Text("No models matched “\(query)”.")
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text("Try a shorter name, an organisation such as “quantilimited”, or “gguf” to list quantised repositories.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        .strokeBorder(theme.chromeBorder, lineWidth: 1)
                )
            } else if results.isEmpty {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Searching Hugging Face for “\(query)”…")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            } else {
                VStack(spacing: 0) {
                    ForEach(results) { result in
                        ShopSearchRow(result: result, onOpen: onOpen)
                        if result.id != results.last?.id {
                            Divider().overlay(theme.hairline).padding(.leading, 51)
                        }
                    }
                }
                .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                        .strokeBorder(theme.chromeBorder, lineWidth: 1)
                )
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("Search failed", systemImage: "exclamationmark.triangle.fill")
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.critical)
            Text(message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            ShopGhostButton(title: "Try again", systemImage: "arrow.clockwise", compact: true, action: onRetry)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.critical.opacity(0.35), lineWidth: 1)
        )
    }
}
