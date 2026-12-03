import AppKit
import LocalStudioCore
import SwiftUI
import UniformTypeIdentifiers

struct ModelsView: View {
    @Environment(AppEnvironment.self) private var environment
    @Environment(\.studioTheme) private var theme

    @State private var selectedVariantID: String?
    @State private var memoryCapGB = 56

    private var model: CatalogModel? {
        environment.catalog.models.first
    }

    private var variant: ModelVariant? {
        guard let model else { return nil }
        if let selectedVariantID, let match = model.variants.first(where: { $0.id == selectedVariantID }) {
            return match
        }
        return model.defaultVariant
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                if let model {
                    modelCard(model)
                    if let variant {
                        fitCard(model: model, variant: variant)
                        variantCard(model: model, variant: variant)
                    }
                    sourcesCard(model)
                } else {
                    emptyCatalog
                }
                libraryCard
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Models")
                .font(theme.fonts.pageTitle)
                .foregroundStyle(theme.textPrimary)
            Text("Verified catalog entries and imported files. Sizes are downloads; the fit card separates memory from SSD.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
            if let error = environment.catalogError {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
            }
        }
    }

    private func modelCard(_ model: CatalogModel) -> some View {
        InspectorCard(model.name) {
            Text(model.summary)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(model.categories, id: \.self) { category in
                    Text(category)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(theme.fieldBackground, in: Capsule())
                }
            }

            Divider().overlay(theme.hairline)
            MetricRow(label: "Architecture", value: model.architecture.kind)
            MetricRow(label: "Parameters", value: model.architecture.parameterSummary)
            MetricRow(label: "Context", value: "\(model.capabilities.contextMax.formatted()) tokens")
            MetricRow(label: "Released", value: model.released)
            MetricRow(label: "Licence", value: model.license.name)
            if let quality = model.quality, let summary = quality.summary {
                MetricRow(label: "Quality", value: summary)
            }
        }
    }

    private func fitCard(model: CatalogModel, variant: ModelVariant) -> some View {
        InspectorCard("64 GB · 262K fit") {
            Text("A fit is a calculation, not a promise. It uses the variant's measured resident figure where one exists and a labelled estimate otherwise.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Text("Memory cap")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Picker("Memory cap", selection: $memoryCapGB) {
                    Text("64 GB").tag(64)
                    Text("56 GB").tag(56)
                    Text("48 GB").tag(48)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 220)
                Spacer()
                Text(variant.engineSummary)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            if let snapshot = environment.snapshot {
                let result = MemoryPlanner.plan(
                    .init(
                        variant: variant,
                        hardware: snapshot,
                        contextTokens: model.capabilities.contextMax,
                        memoryBudgetBytes: UInt64(memoryCapGB) * 1_000_000_000
                    )
                )
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    FitBadge(status: result.status)
                    Text(result.headroomDisplay)
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textSecondary)
                }
                MetricRow(label: "Resident", value: result.residentDisplay, source: .estimated)
                if let ssd = result.ssdDisplay {
                    MetricRow(label: "On SSD", value: ssd, source: .estimated)
                }
                MetricRow(label: "Current GPU limit", value: ByteFormatting.string(bytes: result.currentGPULimitBytes), source: .measured)
                MetricRow(label: "Capacity used", value: "\(memoryCapGB) GB cap − reserve", source: .estimated)
                ForEach(result.explanations, id: \.self) { explanation in
                    Text("• \(explanation)")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if result.status == .needsRaisedLimit {
                    Text("The GPU wired limit must be raised before loading. The privileged helper and its 30-second auto-revert land in M5; this build never changes it.")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.warning)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Text("Scanning this Mac…")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
            }
        }
    }

    private func variantCard(model: CatalogModel, variant: ModelVariant) -> some View {
        InspectorCard("Variant") {
            Picker("Variant", selection: Binding(
                get: { variant.id },
                set: { selectedVariantID = $0 }
            )) {
                ForEach(model.variants) { item in
                    Text(item.quant).tag(item.id)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()

            MetricRow(label: "Format", value: variant.format.uppercased())
            MetricRow(label: "Bits / weight", value: String(format: "%.2f", variant.bitsPerWeight))
            MetricRow(label: "Download", value: variant.displaySize)
            MetricRow(label: "Resident", value: variant.residentDisplaySize, source: .estimated)
            if let ssd = variant.ssdDisplaySize {
                MetricRow(label: "SSD-resident", value: ssd, source: .estimated)
            }
            if let context = variant.measuredAtContext, context > 0 {
                MetricRow(label: "Measured at", value: "\(context.formatted()) tokens")
            }
            MetricRow(label: "Engine", value: variant.engineSummary)
            if let minimum = variant.minimumMacOS {
                MetricRow(label: "Minimum macOS", value: minimum)
            }
            if let notes = variant.notes {
                Text(notes)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Link("Open source page", destination: URL(string: variant.url)!)
                .font(theme.fonts.captionMedium)
        }
    }

    private func sourcesCard(_ model: CatalogModel) -> some View {
        InspectorCard("Sources") {
            ForEach(model.sources, id: \.url) { source in
                Link(source.label, destination: URL(string: source.url)!)
                    .font(theme.fonts.caption)
            }
        }
    }

    private var emptyCatalog: some View {
        InspectorCard("No verified models") {
            Text("The catalog is empty. Entries are added only after their repository, sizes, licence and capabilities have been checked. An empty catalog is deliberate, not a loading failure.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var libraryCard: some View {
        InspectorCard("Your files") {
            HStack {
                Text("Imported GGUF files stay where they are; the library stores paths.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Button("Add GGUF…") { chooseModel() }
                Button("Show folder") {
                    NSWorkspace.shared.activateFileViewerSelecting([environment.paths.modelsDirectory])
                }
            }
            if environment.library.models.isEmpty {
                Text("No models imported yet.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                ForEach(environment.library.models) { local in
                    HStack(spacing: 8) {
                        Image(systemName: local.fileExists ? "checkmark.circle" : "exclamationmark.triangle")
                            .font(.system(size: 10))
                            .foregroundStyle(local.fileExists ? theme.positive : theme.warning)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(local.displayName)
                                .font(theme.fonts.bodyMedium)
                                .foregroundStyle(theme.textPrimary)
                            Text("\(local.displaySize) · \(local.path.deletingLastPathComponent().path)")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button("Use") {
                            environment.chat.selectedModelID = local.id
                        }
                        .buttonStyle(.borderless)
                        Button(role: .destructive) {
                            environment.library.remove(id: local.id)
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
            if let error = environment.library.lastError {
                Text(error)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
            }
        }
    }

    private func chooseModel() {
        let panel = NSOpenPanel()
        panel.title = "Add a GGUF model"
        panel.prompt = "Add"
        panel.allowedContentTypes = [UTType(filenameExtension: "gguf") ?? .data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        environment.library.add(url: url)
    }
}

private struct FitBadge: View {
    @Environment(\.studioTheme) private var theme
    let status: MemoryPlanner.Status

    var body: some View {
        Text(status.title)
            .font(theme.fonts.captionMedium)
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12), in: Capsule())
            .overlay(Capsule().strokeBorder(color.opacity(0.35), lineWidth: 1))
    }

    private var color: Color {
        switch status {
        case .runsGreat: return theme.positive
        case .tight, .needsRaisedLimit: return theme.warning
        case .runsFromSSD: return Brand.cyan
        case .wontFit: return theme.critical
        case .engineUnavailable: return theme.textTertiary
        }
    }
}
