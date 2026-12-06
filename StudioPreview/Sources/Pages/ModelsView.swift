import SwiftUI

struct ModelsView: View {
    @Environment(\.studioTheme) private var theme

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                HarnessModelsCard()
                ModelCatalogCard()
                XenonModelsCard()
                sourcesCard
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Models")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Your live harness, installed models, and verified download links for Qwen4, the Qwen family and the major open-weight models.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var sourcesCard: some View {
        InspectorCard("Sources") {
            Text("Repository, size, licence and capability claims are checked before an entry is added. The catalogue links to official Hugging Face model cards; Hearth never downloads weights on its own.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            MetricRow(label: "Entries", value: "\(ModelCatalog.all.count) catalog models + 2 Xenon recipes")
            MetricRow(label: "Checked", value: ModelCatalog.checkedOn)
            MetricRow(label: "Catalogue schema", value: "1")
        }
    }
}
