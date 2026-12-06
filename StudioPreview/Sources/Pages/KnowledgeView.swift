import AppKit
import SwiftUI

struct KnowledgeView: View {
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var pageWidth: CGFloat = 900

    private var hits: [(document: KnowledgeDocument, chunk: KnowledgeChunk)] {
        features.knowledgeHits()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                searchBar
                if pageWidth < 700 {
                    VStack(spacing: theme.spacing.md) {
                        libraryCard
                        detailColumn
                    }
                } else {
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        libraryCard.frame(width: 286)
                        detailColumn
                    }
                }
                Text("Search runs only over indexed chunks. Markdown, text, CSV, JSON and Swift files are read locally; other types are indexed by name only. Imported text is split into sections and cited as page 1, because the shell cannot read a real page count. Nothing leaves the Mac.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_060, alignment: .leading)
            .measurePageWidth(into: $pageWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Knowledge")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(features.documents.count) documents · \(indexedCount) indexed")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
                Button("Import file…") { importFile() }
            }
            Text("Local retrieval with page or section citations. A result always names the document it came from.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var indexedCount: Int {
        features.documents.filter(\.indexed).count
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11))
                .foregroundStyle(theme.textTertiary)
            TextField("Search every indexed chunk", text: $features.knowledgeQuery)
                .textFieldStyle(.plain)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textPrimary)
            if !features.knowledgeQuery.isEmpty {
                Button {
                    features.knowledgeQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.textTertiary)
                }
                .buttonStyle(.plain)
                .help("Clear search")
            }
            Text("\(hits.count) \(hits.count == 1 ? "hit" : "hits")")
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textTertiary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    private var libraryCard: some View {
        InspectorCard("Library") {
            ForEach(features.documents) { document in
                Button {
                    features.selectedDocID = document.id
                    features.knowledgeQuery = ""
                } label: {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: icon(for: document))
                            .font(.system(size: 11))
                            .foregroundStyle(document.indexed ? theme.accent : theme.warning)
                            .frame(width: 14)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(document.name)
                                .font(theme.fonts.captionMedium)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text("\(document.kind) · \(document.pages) \(document.pages == 1 ? "page" : "pages")")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                        }
                        Spacer(minLength: 0)
                        Circle()
                            .fill(document.indexed ? theme.positive : theme.warning)
                            .frame(width: 5, height: 5)
                    }
                    .padding(.vertical, 4)
                    .padding(.horizontal, 5)
                    .background(
                        features.selectedDocID == document.id ? theme.selectedBackground : Color.clear,
                        in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Divider().overlay(theme.hairline)
            if features.knowledgeIndexing {
                ProgressView(value: features.knowledgeIndexProgress)
                    .progressViewStyle(.linear)
                    .tint(theme.accent)
                Text("Indexing… \(Int(features.knowledgeIndexProgress * 100))%")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            } else {
                Button("Reindex all") { features.reindex() }
                    .controlSize(.small)
                Text("Reindex reads the stored chunks; it does not fetch anything.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder
    private var detailColumn: some View {
        if !features.knowledgeQuery.isEmpty {
            resultsCard
        }
        if let document = features.selectedDocument {
            documentCard(document)
        } else {
            InspectorCard("Document") {
                Text("Choose a document in the library, or search every chunk above.")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textTertiary)
            }
        }
    }

    private var resultsCard: some View {
        InspectorCard("Search results") {
            if hits.isEmpty {
                Text("No chunk contains “\(features.knowledgeQuery)”.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                ForEach(Array(hits.enumerated()), id: \.offset) { _, hit in
                    Button {
                        features.selectedDocID = hit.document.id
                        features.knowledgeQuery = ""
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 6) {
                                Text(hit.document.name)
                                    .font(theme.fonts.captionMedium)
                                    .foregroundStyle(theme.textPrimary)
                                Text("p.\(hit.chunk.page)")
                                    .font(theme.fonts.captionMono)
                                    .foregroundStyle(theme.accent)
                                Spacer()
                                Text(hit.chunk.heading)
                                    .font(theme.fonts.caption)
                                    .foregroundStyle(theme.textTertiary)
                                    .lineLimit(1)
                            }
                            Text(hit.chunk.text)
                                .font(theme.fonts.body)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            theme.fieldBackground.opacity(0.7),
                            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        )
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func documentCard(_ document: KnowledgeDocument) -> some View {
        InspectorCard(document.name) {
            HStack(spacing: 8) {
                Text(document.kind)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(theme.fieldBackground, in: Capsule())
                Text("\(document.pages) pages")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Text(MachineInfo.bytes(UInt64(document.bytes)))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text(document.indexed ? "indexed" : "not indexed")
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(document.indexed ? theme.positive : theme.warning)
            }

            ForEach(document.chunks) { chunk in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(chunk.heading)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Text("p.\(chunk.page)")
                            .font(theme.fonts.captionMono)
                            .foregroundStyle(theme.accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(theme.selectedBackground, in: Capsule())
                    }
                    Text(chunk.text)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(9)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(
                    theme.fieldBackground.opacity(0.65),
                    in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )
            }

            if !document.indexed {
                HStack(spacing: 8) {
                    ProgressView(value: document.progress)
                        .progressViewStyle(.linear)
                        .tint(theme.warning)
                    Text("\(Int(document.progress * 100))%")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                    Button("Index now") { features.reindex() }
                        .controlSize(.small)
                }
            }
        }
    }

    private func icon(for document: KnowledgeDocument) -> String {
        switch document.kind {
        case "Images": return "photo"
        case "Markdown": return "doc.richtext"
        default: return "doc.text"
        }
    }

    private func importFile() {
        let panel = NSOpenPanel()
        panel.title = "Add a document"
        panel.prompt = "Add"
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        features.importDocument(from: url)
    }
}
