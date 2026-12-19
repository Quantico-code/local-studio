import AppKit
import SwiftUI

/// The product page: specs, every engine and file option Hugging Face offers for
/// this repository, and the one Get button that starts the download.
struct ShopProductSheet: View {
    let product: ShopProduct
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @ObservedObject private var shop = ShopStore.shared
    @Environment(\.studioTheme) private var theme
    @Environment(\.dismiss) private var dismiss

    @State private var loading = true
    @State private var variants: [ShopVariant] = []
    @State private var selectedID: String?
    @State private var errorMessage: String?

    private var selectedVariant: ShopVariant? {
        variants.first { $0.id == selectedID }
    }

    private var installedModel: InstalledModel? {
        shop.installedModel(for: product)
    }

    private var selectedIsInstalled: Bool {
        guard let installedModel, let selectedVariant else { return false }
        return installedModel.engine == selectedVariant.engine && installedModel.variantLabel == selectedVariant.label
    }

    private var activeDownload: ShopDownload? {
        shop.activeDownload(for: product)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().overlay(theme.hairline)
            ScrollView {
                VStack(alignment: .leading, spacing: theme.spacing.md) {
                    if let notice = shop.notice, notice.isError {
                        ShopNoticeBanner(notice: notice) { shop.dismissNotice() }
                    }
                    bodyContent
                }
                .padding(theme.spacing.lg)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            Divider().overlay(theme.hairline)
            footer
        }
        .frame(width: 720, height: 620)
        .background(theme.contentBackground)
        .environment(\.studioTheme, theme)
        .onAppear {
            shop.dismissNotice()
            load()
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Brand.mint.opacity(0.26), Brand.cyan.opacity(0.16), Brand.violet.opacity(0.26)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    )
                Image(systemName: product.gated ? "lock.fill" : "shippingbox.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Brand.mint)
            }
            .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(product.name)
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                    ShopBadge(text: product.kind, tint: Brand.cyan)
                    if product.gated { ShopBadge(text: "Gated", tint: theme.warning) }
                }
                Text("\(product.org) · \(product.repo)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                    .textSelection(.enabled)
                Text(product.tagline)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 6)
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(theme.textTertiary)
                    .padding(6)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut(.cancelAction)
            .help("Close")
        }
        .padding(theme.spacing.lg)
    }

    // MARK: - Body

    @ViewBuilder
    private var bodyContent: some View {
        if product.gated {
            gatedCard
        } else if loading {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text("Reading the file list from Hugging Face…")
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textSecondary)
            }
            .padding(.vertical, 26)
        } else if let errorMessage {
            errorCard(errorMessage)
        } else if variants.isEmpty {
            infoCard(
                "No download found",
                "This repository has no GGUF file, no Ollama tag and no full safetensors snapshot. It may hold adapters, datasets or code only. Open the model card to see its files."
            )
        } else {
            ShopSpecsRow(product: product)
            ShopOptionList(
                variants: variants, selectedID: $selectedID,
                installedModel: installedModel, activeDownload: activeDownload
            )
        }
    }

    private var gatedCard: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("Gated repository · request access first", systemImage: "lock.fill")
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Xenon-1 is closed, gated and non-commercial. All four tiers share one licence: personal, academic and other non-commercial use only, with no redistribution, fine-tunes or quantised copies. Request access per person on the Hugging Face page. The repository holds the pipeline code and tiers.json; the weights download on first run.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Link("Request access on Hugging Face", destination: product.url)
                    .font(theme.fonts.captionMedium)
                ShopGhostButton(title: "Copy repo", systemImage: "doc.on.doc", compact: true) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(product.repo, forType: .string)
                }
            }
            Text("The Xenon pipeline also has its own setup page under 3D.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.warning.opacity(0.08), in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.warning.opacity(0.3), lineWidth: 1)
        )
    }

    private func errorCard(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("Could not read this repository", systemImage: "exclamationmark.triangle.fill")
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.critical)
            Text(message)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ShopGradientButton(title: "Try again", systemImage: "arrow.clockwise") { load() }
                Link("Open on Hugging Face", destination: product.url)
                    .font(theme.fonts.captionMedium)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.critical.opacity(0.35), lineWidth: 1)
        )
    }

    private func infoCard(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(theme.fonts.bodyMedium)
                .foregroundStyle(theme.textPrimary)
            Text(text)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Link("Open on Hugging Face", destination: product.url)
                .font(theme.fonts.captionMedium)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardBackground, in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(footerHeading)
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1)
                footerSubtitle
            }
            Spacer(minLength: 8)
            if let model = installedModel, !selectedIsInstalled, selectedVariant != nil {
                ShopGhostButton(title: "Use installed", systemImage: "play.fill") {
                    shop.use(model, harness: harness, store: store)
                    dismiss()
                }
            }
            ShopGhostButton(title: "Close") { dismiss() }
            footerPrimary
        }
        .padding(.horizontal, theme.spacing.lg)
        .padding(.vertical, 12)
    }

    private var footerHeading: String {
        if product.gated { return "Gated model" }
        if loading { return "Reading files…" }
        if errorMessage != nil { return "Not available yet" }
        if let model = installedModel, selectedIsInstalled || selectedVariant == nil {
            return "In your library · \(model.variantLabel)"
        }
        if let variant = selectedVariant {
            return "\(variant.engine.rawValue) · \(variant.label)"
        }
        return "Choose an option"
    }

    private var footerSubtitle: some View {
        Group {
            if let variant = selectedVariant, !product.gated, !loading, errorMessage == nil, !(installedModel != nil && selectedIsInstalled) {
                let available = ShopPaths.availableBytes(at: shop.root)
                if variant.bytes > 0, !ShopPaths.fits(required: variant.bytes, available: available) {
                    Text("\(variant.detail) · needs more free space than this disk has")
                        .foregroundStyle(theme.warning)
                } else {
                    Text("\(variant.detail) · saved to Application Support/Quanti AI/Models")
                        .foregroundStyle(theme.textTertiary)
                }
            } else if product.gated {
                Text("Request access on Hugging Face first.")
                    .foregroundStyle(theme.textTertiary)
            } else {
                Text("Free to download. Weights come straight from huggingface.co.")
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .font(theme.fonts.caption)
        .lineLimit(1)
    }

    @ViewBuilder
    private var footerPrimary: some View {
        if product.gated || loading || errorMessage != nil {
            EmptyView()
        } else if let model = installedModel, selectedIsInstalled || selectedVariant == nil {
            ShopGradientButton(title: "Use in Chat", systemImage: "bubble.left.fill") {
                shop.use(model, harness: harness, store: store)
                dismiss()
            }
        } else if let variant = selectedVariant {
            if activeDownload != nil || shop.isPreparing(product) {
                ShopGradientButton(title: activeDownload != nil ? "Downloading…" : "Checking files…", systemImage: "arrow.down.circle", enabled: false) {}
            } else if !fitsOnDisk(variant) {
                ShopGradientButton(title: "Not enough free disk space", systemImage: "externaldrive.badge.xmark", enabled: false) {}
            } else {
                ShopGradientButton(
                    title: variant.isOllama ? "Get · Ollama pull" : "Get · \(MachineInfo.shopBytes(variant.bytes))",
                    systemImage: "arrow.down.circle.fill"
                ) {
                    shop.begin(product: product, variant: variant, harness: harness, store: store)
                    dismiss()
                }
            }
        }
    }

    private func fitsOnDisk(_ variant: ShopVariant) -> Bool {
        variant.bytes <= 0 || ShopPaths.fits(required: variant.bytes, available: ShopPaths.availableBytes(at: shop.root))
    }

    // MARK: - Loading

    private func load() {
        guard !product.gated else {
            loading = false
            return
        }
        loading = true
        errorMessage = nil
        HuggingFaceClient.fetchModel(repo: product.repo, token: shop.token()) { result in
            loading = false
            switch result {
            case .success(let detail):
                variants = HuggingFaceCodec.variants(product: product, files: detail.files)
                selectedID = HuggingFaceCodec.defaultVariant(
                    variants, ollamaReachable: shop.ollamaReachable(harness)
                )?.id ?? variants.first?.id
            case .failure(let error):
                errorMessage = error.localizedDescription
            }
        }
    }
}
