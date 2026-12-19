import SwiftUI

/// The spec strip on a product page: parameters, context, licence, shelf.
struct ShopSpecsRow: View {
    let product: ShopProduct
    @Environment(\.studioTheme) private var theme

    var body: some View {
        HStack(spacing: 8) {
            specBox("Parameters", product.params)
            specBox("Context", product.context)
            specBox("Licence", product.license)
            specBox("Shelf", product.shelf.title)
        }
    }

    private func specBox(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 8.5, weight: .bold))
                .tracking(0.6)
                .foregroundStyle(theme.textTertiary)
            Text(value)
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
        }
        .padding(9)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.fieldBackground.opacity(0.7), in: RoundedRectangle(cornerRadius: theme.corners.badge + 3, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.badge + 3, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }
}

/// Every download choice grouped by engine (MLX, Ollama, llama.cpp). The
/// selection drives the sheet's single Get button.
struct ShopOptionList: View {
    let variants: [ShopVariant]
    @Binding var selectedID: String?
    let installedModel: InstalledModel?
    let activeDownload: ShopDownload?
    @Environment(\.studioTheme) private var theme

    var body: some View {
        ForEach(ShopEngine.allCases) { engine in
            let list = variants.filter { $0.engine == engine }
            if !list.isEmpty {
                engineSection(engine, list)
            }
        }
    }

    private func engineSection(_ engine: ShopEngine, _ list: [ShopVariant]) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top, spacing: 7) {
                EnginePill(engine: engine)
                Text(engineBlurb(engine))
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Text("\(list.count)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
            VStack(spacing: 0) {
                ForEach(list) { variant in
                    variantRow(variant)
                    if variant.id != list.last?.id {
                        Divider().overlay(theme.hairline).padding(.leading, 34)
                    }
                }
            }
            .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )
        }
    }

    private func engineBlurb(_ engine: ShopEngine) -> String {
        switch engine {
        case .mlx:
            return ShopServers.isAppleSilicon
                ? "Apple Silicon · Use starts mlx_lm.server on port 8081."
                : "Apple Silicon only · you can download it here, but this Intel Mac cannot run MLX."
        case .ollama:
            return "Pulls into Ollama's own model store; Use then selects the tag for chat."
        case .llama:
            return "GGUF files · Use starts llama-server, or adds the file to Ollama when llama-server is not installed."
        }
    }

    private func variantRow(_ variant: ShopVariant) -> some View {
        let selected = variant.id == selectedID
        let installed = installedModel.map { $0.engine == variant.engine && $0.variantLabel == variant.label } ?? false
        let downloading = activeDownload.map { $0.variant.id == variant.id } ?? false
        return Button {
            selectedID = variant.id
        } label: {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 12))
                    .foregroundStyle(selected ? theme.accent : theme.textTertiary)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(variant.label)
                            .font(theme.fonts.bodyMedium)
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                        if variant.recommended { ShopBadge(text: "Recommended", tint: Brand.mint) }
                        if installed { ShopBadge(text: "Installed", tint: theme.positive) }
                        if downloading { ShopBadge(text: "Downloading", tint: Brand.cyan) }
                    }
                    Text(variant.detail)
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textSecondary)
                    if let note = variant.note, !note.isEmpty {
                        Text(note)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 6)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
