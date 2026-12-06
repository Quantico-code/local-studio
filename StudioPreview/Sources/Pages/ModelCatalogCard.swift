import AppKit
import SwiftUI

struct ModelCatalogCard: View {
    @Environment(\.studioTheme) private var theme
    @State private var query = ""
    @State private var familyID = "all"
    @State private var showAll = false

    private var family: CatalogFamily? {
        CatalogFamily(rawValue: familyID)
    }

    private var filtered: [CatalogModel] {
        ModelCatalog.all.filter { model in
            (family == nil || model.family == family)
                && (query.isEmpty
                    || model.name.localizedCaseInsensitiveContains(query)
                    || model.repo.localizedCaseInsensitiveContains(query)
                    || model.kind.localizedCaseInsensitiveContains(query))
        }
    }

    /// The full catalogue is 47 rows; rendering every link during window setup
    /// is slow on an older Intel Mac, so the card starts with a short list.
    private var visible: [CatalogModel] {
        showAll ? filtered : Array(filtered.prefix(12))
    }

    var body: some View {
        InspectorCard("Download models") {
            Text("Official Hugging Face repositories, checked \(ModelCatalog.checkedOn). Download buttons open the model card; Ollama commands copy the matching local tag. Nothing is downloaded by Hearth.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            if let featured = ModelCatalog.featured {
                featuredRow(featured)
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 3) {
                    ForEach(["all"] + CatalogFamily.allCases.map(\.rawValue), id: \.self) { value in
                        Button {
                            familyID = value
                        } label: {
                            Text(value == "all" ? "All" : value)
                                .font(theme.fonts.captionMedium)
                                .foregroundStyle(familyID == value ? theme.textPrimary : theme.textTertiary)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 4)
                                .background(familyID == value ? theme.cardBackground : .clear, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(3)
                .background(theme.fieldBackground, in: Capsule())

                HStack(spacing: 5) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 10))
                        .foregroundStyle(theme.textTertiary)
                    TextField("Filter models", text: $query)
                        .textFieldStyle(.plain)
                        .font(theme.fonts.caption)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )
            }

            HStack {
                Text("\(filtered.count) models")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text("Links open in your browser")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            ForEach(visible) { model in
                catalogRow(model)
                if model.id != visible.last?.id {
                    Divider().overlay(theme.hairline)
                }
            }
            if filtered.count > 12 {
                Button(showAll ? "Show fewer" : "Show all \(filtered.count) models") {
                    showAll.toggle()
                }
                .buttonStyle(.borderless)
                .font(theme.fonts.captionMedium)
            }
        }
    }

    private func featuredRow(_ model: CatalogModel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Text("NEW")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(Color(studioHex: 0x0B1020))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Brand.mint, in: Capsule())
                Text(model.name)
                    .font(theme.fonts.sectionTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(model.license)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            Text("\(model.params) · \(model.context) context · released 4 Dec 2026")
                .font(theme.fonts.captionMono)
                .foregroundStyle(theme.textSecondary)
            Text(model.note)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Link(destination: model.url) {
                    Label("Download on Hugging Face", systemImage: "arrow.down.circle")
                        .font(theme.fonts.captionMedium)
                }
                if let command = model.pullCommand {
                    copyButton(command, title: "Copy ollama pull")
                }
                Spacer()
            }
        }
        .padding(11)
        .background(
            LinearGradient(
                colors: [Brand.mint.opacity(0.14), Brand.violet.opacity(0.10)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(Brand.mint.opacity(0.35), lineWidth: 1)
        )
    }

    private func catalogRow(_ model: CatalogModel) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(model.name)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text(model.kind)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(theme.textTertiary)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(theme.fieldBackground, in: Capsule())
                }
                Text("\(model.params) · \(model.context) · \(model.license)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                Text(model.note)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 5) {
                Link("Download", destination: model.url)
                    .font(theme.fonts.captionMedium)
                if let command = model.pullCommand {
                    copyButton(command, title: "Copy pull")
                } else {
                    copyButton(model.repo, title: "Copy repo")
                }
            }
            .frame(width: 108, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }

    private func copyButton(_ value: String, title: String) -> some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(value, forType: .string)
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .medium))
        }
        .buttonStyle(.borderless)
        .foregroundStyle(theme.textSecondary)
        .help(value)
    }
}
