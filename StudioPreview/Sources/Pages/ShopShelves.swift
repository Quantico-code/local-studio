import SwiftUI

/// One of the two Rune hero cards at the top of the shop.
struct ShopHeroCard: View {
    let product: ShopProduct
    let onOpen: (ShopProduct) -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                Text(product.id == "rune-2" ? "NEW RELEASE" : "ORIGINAL RELEASE")
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.7)
                    .foregroundStyle(Brand.deepInk)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Brand.mint, in: Capsule())
                Spacer(minLength: 4)
                Text("Quanti AI · \(product.kind)")
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(1)
            }
            Text(product.name)
                .font(.system(size: 25, weight: .bold))
                .foregroundStyle(theme.textPrimary)
            Text(product.tagline)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 2)
            HStack(spacing: 5) {
                ShopBadge(text: product.params, tint: Brand.cyan)
                ForEach(product.badges.prefix(2), id: \.self) { badge in
                    ShopBadge(text: badge)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 8) {
                ShopGetControl(product: product, compact: false, detailsTitle: "Choose files") {
                    onOpen(product)
                }
                Spacer(minLength: 4)
                Link(destination: product.url) {
                    HStack(spacing: 3) {
                        Text("Model card")
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textSecondary)
                }
            }
            HStack(spacing: 5) {
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
                Text(product.license + " · live on Hugging Face · downloads go to your library")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 218, alignment: .topLeading)
        .background(
            ZStack {
                theme.cardBackground
                LinearGradient(
                    colors: [
                        Brand.mint.opacity(product.id == "rune-2" ? 0.20 : 0.10),
                        Brand.cyan.opacity(0.08),
                        Brand.violet.opacity(product.id == "rune-2" ? 0.18 : 0.10)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: theme.corners.card + 2, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card + 2, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Brand.mint.opacity(0.65), Brand.cyan.opacity(0.25), Brand.violet.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}

/// A shelf product card: name, tagline, spec line, Get and Details.
struct ShopProductCard: View {
    let product: ShopProduct
    let onOpen: (ShopProduct) -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(product.org.uppercased())
                    .font(.system(size: 8.5, weight: .bold))
                    .tracking(0.6)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let badge = product.badges.first {
                    ShopBadge(text: badge, tint: product.org == "Quanti AI" ? Brand.cyan : nil)
                }
            }
            Text(product.name)
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .lineLimit(1)
            Text(product.tagline)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Spacer(minLength: 2)
            HStack(spacing: 5) {
                Text(product.params)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                if product.context != "—" {
                    Text("· \(product.context)")
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                Text(product.license)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
            }
            ShopGetControl(product: product, compact: true) {
                onOpen(product)
            }
        }
        .padding(11)
        .frame(maxWidth: .infinity, minHeight: 178, alignment: .topLeading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }
}

struct ShopGrid: View {
    let products: [ShopProduct]
    let onOpen: (ShopProduct) -> Void

    private let columns = [GridItem(.adaptive(minimum: 248, maximum: 380), spacing: 10, alignment: .top)]

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
            ForEach(products) { product in
                ShopProductCard(product: product, onOpen: onOpen)
            }
        }
    }
}

/// One row in the "All of Hugging Face" search results.
struct ShopSearchRow: View {
    let result: HFSearchResult
    let onOpen: (HFSearchResult) -> Void
    @Environment(\.studioTheme) private var theme

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill((result.gated ? theme.warning : Brand.cyan).opacity(0.14))
                Image(systemName: result.gated ? "lock.fill" : "shippingbox.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(result.gated ? theme.warning : Brand.cyan)
            }
            .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(result.name)
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                    Text(result.org)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                }
                HStack(spacing: 7) {
                    if let pipeline = result.pipelineTag {
                        Text(pipeline.replacingOccurrences(of: "-", with: " "))
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                    }
                    Label(Self.compact(result.downloads), systemImage: "arrow.down")
                    Label(Self.compact(result.likes), systemImage: "heart")
                    if let license = result.license {
                        Text(license)
                    }
                }
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .lineLimit(1)
            }
            Spacer(minLength: 8)
            ShopGetControl(product: result.product, compact: true, detailsTitle: "Files") {
                onOpen(result)
            }
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 8)
    }

    static func compact(_ value: Int) -> String {
        if value >= 1_000_000 { return String(format: "%.1fM", Double(value) / 1_000_000) }
        if value >= 1_000 { return String(format: "%.1fK", Double(value) / 1_000) }
        return "\(value)"
    }
}

/// One row in "In your library": an installed model with Use and Remove.
struct ShopLibraryRow: View {
    let model: InstalledModel
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @ObservedObject private var shop = ShopStore.shared
    @Environment(\.studioTheme) private var theme

    private var inUse: Bool {
        guard let tag = model.ollamaTag ?? (model.engine == .ollama ? model.name : nil) else {
            return harness.activeID == model.engine.harnessID && harness.activeModel == model.name
        }
        return harness.activeID == "ollama" && harness.activeModel == tag
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(Color(studioHex: model.engine.accentHex).opacity(0.14))
                    Image(systemName: model.engine.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(studioHex: model.engine.accentHex))
                }
                .frame(width: 30, height: 30)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(model.name)
                            .font(theme.fonts.bodyMedium)
                            .foregroundStyle(theme.textPrimary)
                            .lineLimit(1)
                        if inUse {
                            ShopBadge(text: "In chat", tint: theme.positive)
                        }
                        if !model.owned {
                            ShopBadge(text: "Imported")
                        }
                        if model.availabilityIssue != nil {
                            ShopBadge(text: "Not runnable", tint: theme.critical)
                        }
                    }
                    Text(model.repo.isEmpty ? model.variantLabel : "\(model.repo) · \(model.variantLabel)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                    if let issue = model.availabilityIssue {
                        Text(issue)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.critical)
                            .lineLimit(2)
                    }
                }
                Spacer(minLength: 6)
                EnginePill(engine: model.engine)
                if model.bytes > 0 {
                    Text(MachineInfo.shopBytes(model.bytes))
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                        .lineLimit(1)
                }
                ShopGradientButton(title: inUse ? "Open" : "Use", systemImage: "bubble.left.fill", compact: true) {
                    shop.use(model, harness: harness, store: store)
                }
                if model.owned {
                    Button {
                        shop.remove(model, harness: harness)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.textTertiary)
                            .padding(5)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(model.engine == .ollama ? "Delete \(model.ollamaTag ?? model.name) from Ollama" : "Delete this download")
                }
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 9)
            Divider().overlay(theme.hairline).padding(.leading, 51)
        }
    }
}
