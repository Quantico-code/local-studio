import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ModelsView: View {
    @EnvironmentObject private var store: PreviewStore
    @Environment(\.studioTheme) private var theme
    @State private var selectedVariantID = "stq"
    @State private var addingError: String?

    private let variants = [
        (id: "stq", name: "STQ 2.75 bpw", download: "48.2 GB", resident: "52.4 GB", note: "Needs an expert/streaming engine and a raised GPU limit."),
        (id: "iq4", name: "AD-3.84bpw-IQ4_XS-M64", download: "61.8 GB", resident: "66.1 GB", note: "Too large for a 64 GB machine once the OS is resident.")
    ]

    private var variant: (id: String, name: String, download: String, resident: String, note: String) {
        variants.first(where: { $0.id == selectedVariantID }) ?? variants[0]
    }

    private var fit: (title: String, color: Color, headroom: String) {
        switch store.capGB {
        case 64: return ("Runs well", theme.positive, "+11.6 GB")
        case 56: return ("Tight", theme.warning, "+3.6 GB")
        default: return ("Won't fit", theme.critical, "−4.4 GB")
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                modelCard
                XenonModelsCard()
                fitCard
                variantCard
                sourcesCard
                libraryCard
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
            Text("Verified catalog entries and imported files. Sizes are downloads; the fit card separates memory from SSD.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
            if let addingError {
                Text(addingError)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.critical)
            }
        }
    }

    private var modelCard: some View {
        InspectorCard("Qwen3.8-Flash-Next") {
            Text("A 125B MoE (6B active) with a separate 51B n-gram table and a 4B MTP head. Hybrid Gated DeltaNet + Qwen Sparse Attention, native 262,144-token context, text/image/video input and thinking levels. The n-gram table is the part that can stay on SSD; a 64 GB Mac still needs an expert/streaming engine and a raised GPU limit.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(["Text", "Image", "Video", "Reasoning"], id: \.self) { category in
                    Text(category)
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(theme.fieldBackground, in: Capsule())
                }
            }

            Divider().overlay(theme.hairline)
            MetricRow(label: "Architecture", value: "MoE · Gated DeltaNet")
            MetricRow(label: "Parameters", value: "125B total · 6B active")
            MetricRow(label: "Context", value: "262,144 tokens")
            MetricRow(label: "Licence", value: "Qwen Community 1.0")
            MetricRow(label: "Quality", value: "Sample catalogue value")
        }
    }

    private var fitCard: some View {
        InspectorCard("Fit on this Mac") {
            Text("A fit is a calculation, not a promise. It uses the variant's resident figure and the chosen memory cap; it is not a benchmark.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                Text("Memory cap")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Picker("Memory cap", selection: $store.capGB) {
                    Text("64 GB").tag(64)
                    Text("56 GB").tag(56)
                    Text("48 GB").tag(48)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(maxWidth: 220)
                Spacer()
                Text("\(MachineInfo.bytes(MachineInfo.memoryBytes)) installed")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(fit.title)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(fit.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(fit.color.opacity(0.12), in: Capsule())
                    .overlay(Capsule().strokeBorder(fit.color.opacity(0.35), lineWidth: 1))
                Text(fit.headroom)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Text("\(store.capGB) GB cap")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
            MetricRow(label: "Resident", value: variant.resident, source: .estimated)
            MetricRow(label: "On SSD", value: "4.1 GB", source: .estimated)
            MetricRow(label: "Current GPU limit", value: "—")
            Text("• Resident weights fit; the n-gram table streams from SSD.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
            if store.capGB != 64 {
                Text("The GPU wired limit must be raised before loading. The full app does this with a privileged helper and a 30-second auto-revert; this shell never changes it.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var variantCard: some View {
        InspectorCard("Variant") {
            Picker("Variant", selection: $selectedVariantID) {
                ForEach(variants, id: \.id) { item in
                    Text(item.name).tag(item.id)
                }
            }
            .pickerStyle(.menu)
            .labelsHidden()

            MetricRow(label: "Format", value: "GGUF")
            MetricRow(label: "Bits / weight", value: selectedVariantID == "stq" ? "2.75" : "3.84")
            MetricRow(label: "Download", value: variant.download)
            MetricRow(label: "Resident", value: variant.resident, source: .estimated)
            MetricRow(label: "Measured at", value: "262,144 tokens")
            MetricRow(label: "Minimum macOS", value: "26.2")
            Text(variant.note)
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var sourcesCard: some View {
        InspectorCard("Sources") {
            Text("Repository, size, licence and capability claims are checked before an entry is added. The preview shell ships one sample GGUF entry plus the two Xenon recipes above.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            MetricRow(label: "Entries", value: "1 GGUF sample + 2 Xenon recipes")
            MetricRow(label: "Catalogue schema", value: "1")
        }
    }

    private var libraryCard: some View {
        InspectorCard("Your files") {
            HStack {
                Text("Imported GGUF files stay where they are; the library stores paths.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Button("Add GGUF…") { addModel() }
            }
            if store.library.isEmpty {
                Text("No models imported yet.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            } else {
                ForEach(store.library) { local in
                    HStack(spacing: 8) {
                        Image(systemName: local.exists ? "checkmark.circle" : "exclamationmark.triangle")
                            .font(.system(size: 10))
                            .foregroundStyle(local.exists ? theme.positive : theme.warning)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(local.name)
                                .font(theme.fonts.bodyMedium)
                                .foregroundStyle(theme.textPrimary)
                                .lineLimit(1)
                            Text("\(local.size) · \(local.folder)")
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Button("Use") {
                            store.modelName = local.name
                                .replacingOccurrences(of: ".gguf", with: "")
                            store.modelFile = local.name
                            store.log("models · selected \(local.name)")
                        }
                        .buttonStyle(.borderless)
                        Button {
                            store.library.removeAll { $0.id == local.id }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }

    private func addModel() {
        let panel = NSOpenPanel()
        panel.title = "Add a GGUF model"
        panel.prompt = "Add"
        panel.allowedContentTypes = [UTType(filenameExtension: "gguf") ?? .data]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        store.library.append(
            DemoLibraryFile(
                name: url.lastPathComponent,
                size: MachineInfo.bytes(UInt64(size)),
                folder: url.deletingLastPathComponent().path,
                exists: true
            )
        )
        store.log("models · imported \(url.lastPathComponent)")
        addingError = nil
    }
}
