import SwiftUI

/// The Model Shop: a storefront in front of Hugging Face. Featured Rune cards,
/// curated shelves, live search over every public repository, and a library of
/// installed models with a Use button that opens Chat on the chosen engine.
struct ModelsView: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var harness: HarnessStore
    @ObservedObject private var shop = ShopStore.shared
    @Environment(\.studioTheme) private var theme

    @State private var query = ""
    @State private var submittedQuery = ""
    @State private var results: [HFSearchResult] = []
    @State private var searching = false
    @State private var searchError: String?
    @State private var searchTimer: Timer?
    @State private var selectedProduct: ShopProduct?
    @State private var showTokenSheet = false
    @State private var tokenDraft = ""

    private let suggestions = ["rune", "qwen3", "llama", "gemma", "deepseek", "gguf"]
    private let grid = [GridItem(.adaptive(minimum: 320, maximum: 520), spacing: 10, alignment: .top)]

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.lg) {
                header
                if let notice = shop.notice {
                    ShopNoticeBanner(notice: notice) { shop.dismissNotice() }
                }
                ShopEngineStrip()
                transfers
                if trimmedQuery.isEmpty {
                    heroRow
                    shelves
                } else {
                    ShopSearchShelf(
                        query: trimmedQuery, results: results, searching: searching,
                        error: searchError, suggestions: suggestions,
                        onSuggest: chooseSuggestion,
                        onRetry: { runSearch(trimmedQuery) },
                        onOpen: { selectedProduct = $0.product }
                    )
                }
                libraryShelf
                footerNote
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_040, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(theme.contentBackground)
        .onAppear { harness.start() }
        .onDisappear { searchTimer?.invalidate() }
        .sheet(item: $selectedProduct) { product in
            ShopProductSheet(product: product)
                .environmentObject(store)
                .environmentObject(harness)
        }
        .sheet(isPresented: $showTokenSheet) { tokenSheet }
    }

    // MARK: - Header and search

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Model Shop")
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(theme.textPrimary)
                    Text("Fast, smart, offline. Get Rune 2, Rune 1 or any model on Hugging Face. Click Get to download, then Use to chat.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Link(destination: ShopCatalog.quantiOrgURL) {
                    HStack(spacing: 4) {
                        Text("quantilimited")
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 8, weight: .bold))
                    }
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textSecondary)
                }
                .help("Quanti AI on Hugging Face")
            }
            searchBar
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12))
                    .foregroundStyle(theme.textTertiary)
                TextField("Search every model on Hugging Face — try “qwen3” or “gguf”", text: $query)
                    .textFieldStyle(.plain)
                    .font(theme.fonts.body)
                    .foregroundStyle(theme.textPrimary)
                    .onChange(of: query) { value in queryChanged(value) }
                if !query.isEmpty {
                    Button {
                        query = ""
                        queryChanged("")
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textTertiary)
                    }
                    .buttonStyle(.plain)
                    .help("Clear search")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(theme.fieldBackground.opacity(0.9), in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )
            ShopGhostButton(
                title: shop.tokenPresent ? "Token saved" : "Add HF token",
                systemImage: "key.fill",
                tint: shop.tokenPresent ? theme.positive : nil
            ) {
                tokenDraft = ""
                showTokenSheet = true
            }
            .help("Optional read token for gated or private repositories")
        }
    }

    private var tokenSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Hugging Face read token")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Button("Close") { showTokenSheet = false }
                    .keyboardShortcut(.cancelAction)
            }
            Text("Only needed for gated or private repositories, such as Xenon-1. A read token from huggingface.co/settings/tokens is stored in the login Keychain and sent only to huggingface.co.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            SecureField(shop.tokenPresent ? "Token saved — paste to replace" : "hf_…", text: $tokenDraft)
                .textFieldStyle(.roundedBorder)
                .font(theme.fonts.body)
                .onSubmit { saveToken() }
            HStack(spacing: 8) {
                ShopGradientButton(
                    title: "Save token", systemImage: "key.fill",
                    enabled: !tokenDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ) {
                    saveToken()
                }
                if shop.tokenPresent {
                    ShopGhostButton(title: "Remove token", tint: theme.critical) {
                        shop.saveToken("")
                        tokenDraft = ""
                        showTokenSheet = false
                    }
                }
                Spacer()
                Link("Create a token", destination: URL(string: "https://huggingface.co/settings/tokens")!)
                    .font(theme.fonts.captionMedium)
            }
        }
        .padding(18)
        .frame(width: 500, height: 230, alignment: .topLeading)
        .background(theme.contentBackground)
        .environment(\.studioTheme, theme)
    }

    private func saveToken() {
        shop.saveToken(tokenDraft)
        tokenDraft = ""
        showTokenSheet = false
    }

    private func chooseSuggestion(_ suggestion: String) {
        searchTimer?.invalidate()
        query = suggestion
        runSearch(suggestion)
    }

    private func queryChanged(_ value: String) {
        searchTimer?.invalidate()
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            submittedQuery = ""
            results = []
            searching = false
            searchError = nil
            return
        }
        searching = true
        searchError = nil
        let timer = Timer(timeInterval: 0.45, repeats: false) { _ in
            runSearch(trimmed)
        }
        RunLoop.main.add(timer, forMode: .common)
        searchTimer = timer
    }

    private func runSearch(_ text: String) {
        submittedQuery = text
        searching = true
        searchError = nil
        HuggingFaceClient.search(text, token: shop.token()) { result in
            guard text == submittedQuery else { return }
            searching = false
            switch result {
            case .success(let rows):
                results = rows
            case .failure(let error):
                results = []
                searchError = error.localizedDescription
            }
        }
    }

    // MARK: - Transfers

    @ViewBuilder
    private var transfers: some View {
        if !shop.downloads.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                ShopSectionHeader(
                    title: "Transfers",
                    subtitle: nil,
                    trailing: shop.downloads.filter { $0.state.isActive }.count > 0 ? "Working…" : "Recent"
                )
                ForEach(Array(shop.downloads.prefix(3))) { download in
                    ShopTransferRow(download: download)
                }
            }
        }
    }

    // MARK: - Storefront

    private var heroRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            ShopSectionHeader(
                title: "The Rune release",
                subtitle: "Quanti AI's deep-coding specialists, live on Hugging Face. Apache-2.0.",
                trailing: "December 2026"
            )
            LazyVGrid(columns: grid, alignment: .leading, spacing: 10) {
                ForEach(ShopCatalog.heroProducts) { product in
                    ShopHeroCard(product: product, onOpen: { selectedProduct = $0 })
                }
            }
        }
    }

    private var shelves: some View {
        ForEach(ShopShelf.allCases) { shelf in
            if !ShopCatalog.products(on: shelf).isEmpty {
                shelfBlock(shelf)
            }
        }
    }

    private func shelfBlock(_ shelf: ShopShelf) -> some View {
        let items = ShopCatalog.products(on: shelf)
        return VStack(alignment: .leading, spacing: 8) {
            ShopSectionHeader(title: shelf.title, subtitle: shelf.subtitle, trailing: "\(items.count) models")
            ShopGrid(products: items) { product in
                selectedProduct = product
            }
        }
    }

    // MARK: - Library

    private var libraryShelf: some View {
        let items = shop.library(ollamaModels: harness.ollamaModels)
        return VStack(alignment: .leading, spacing: 8) {
            ShopSectionHeader(
                title: "In your library",
                subtitle: "Installed in Quanti AI or already in Ollama. Press Use to open it in Chat.",
                trailing: items.isEmpty ? nil : "\(items.count) ready"
            )
            if items.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Nothing installed yet.")
                        .font(theme.fonts.bodyMedium)
                        .foregroundStyle(theme.textPrimary)
                    Text("Press Get on Rune 2, Rune 1 or any model above. The download lands here, and Use starts the engine and opens Chat.")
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
            } else {
                VStack(spacing: 0) {
                    ForEach(items) { model in
                        ShopLibraryRow(model: model)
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

    private var footerNote: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "lock.shield")
                .font(.system(size: 10))
                .foregroundStyle(theme.textTertiary)
            Text("Weights come straight from huggingface.co. Downloads are stored in ~/Library/Application Support/Quanti AI/Models; Ollama tags stay in Ollama's own store. Nothing about your library is uploaded.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
