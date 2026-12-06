import SwiftUI

struct ImageStudioView: View {
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var features: FeatureStore
    @Environment(\.studioTheme) private var theme
    @State private var promptHeight = ComposerMetrics.minTextHeight
    @State private var pageWidth: CGFloat = 900

    private let styles = ["Cinematic", "Painterly", "Material", "Concept"]
    private let aspects = ["16:9", "1:1", "9:16"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                promptCard
                samplingCard
                if let image = features.selectedImage {
                    detailCard(image)
                }
                gallery
                Text("The gallery contains illustrations made for the preview shell; Generate runs a local simulation and adds a sample. No diffusion engine is bundled, and nothing is uploaded.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1000, alignment: .leading)
            .measurePageWidth(into: $pageWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Image")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("\(features.images.count) images · sample engine")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.chromeBorder, lineWidth: 1))
            }
            Text("Prompt, sample and review stills on this Mac. Every result keeps its seed and steps so a direction can be repeated.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var promptCard: some View {
        InspectorCard("Prompt") {
            ZStack(alignment: .topLeading) {
                if features.imagePrompt.isEmpty {
                    Text("Describe the image")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textTertiary)
                        .padding(ComposerMetrics.placeholderPadding)
                }
                ComposerField(text: $features.imagePrompt, height: $promptHeight, theme: theme)
                    .frame(height: promptHeight)
            }
            .padding(ComposerMetrics.outerPadding)
            .background(theme.fieldBackground)
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                    .strokeBorder(theme.chromeBorder, lineWidth: 1)
            )

            TextField("Negative prompt", text: $features.imageNegative)
                .textFieldStyle(.plain)
                .font(theme.fonts.body)
                .foregroundStyle(theme.textPrimary)
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .background(theme.fieldBackground, in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )

            Text("The negative prompt is stored with each result; the sample engine does not use it.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 6) {
                ForEach(styles, id: \.self) { style in
                    Button {
                        features.imageStyle = style
                    } label: {
                        Text(style)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(features.imageStyle == style ? theme.textPrimary : theme.textTertiary)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(
                                features.imageStyle == style ? theme.selectedBackground : Color.clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 4)
                Text(features.imageAspect)
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }

            if features.imageRunning {
                ProgressView(value: features.imageProgress)
                    .progressViewStyle(.linear)
                    .tint(theme.accent)
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Sampling \(Int(features.imageProgress * Double(features.imageSteps)))/\(features.imageSteps) steps")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textSecondary)
                    Spacer()
                    Button("Stop") { features.stopImage() }
                        .controlSize(.small)
                }
            } else {
                HStack(spacing: 8) {
                    Button {
                        features.generateImage()
                    } label: {
                        Label("Generate", systemImage: "sparkles")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(theme.accent)
                    .disabled(features.imagePrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    Spacer()
                    Text("2.2 s · simulated")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
    }

    private var samplingCard: some View {
        InspectorCard("Sampling") {
            Picker("Aspect", selection: $features.imageAspect) {
                ForEach(aspects, id: \.self) { aspect in
                    Text(aspect).tag(aspect)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 220)

            HStack {
                Text("Steps")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Slider(value: Binding(
                    get: { Double(features.imageSteps) },
                    set: { features.imageSteps = Int($0) }
                ), in: 8...50, step: 1)
                .frame(maxWidth: 320)
                Text("\(features.imageSteps)")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textPrimary)
                    .frame(width: 26, alignment: .trailing)
            }

            Stepper("Seed \(features.imageSeed)", value: $features.imageSeed, in: 0...999_999)
                .font(theme.fonts.caption)

            Divider().overlay(theme.hairline)
            MetricRow(label: "Model", value: "SDXL · local")
            MetricRow(label: "Engine", value: "sample, not loaded")
            MetricRow(label: "Precision", value: "fp16")
            MetricRow(label: "Memory", value: "—")
            Text("Resolution follows the aspect: 1024 on the long edge.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var gallery: some View {
        VStack(alignment: .leading, spacing: theme.spacing.sm) {
            HStack {
                Text("GALLERY")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text("Click to inspect")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 168), spacing: 10)],
                spacing: 10
            ) {
                ForEach(features.images) { image in
                    Button {
                        features.selectedImageID = image.id
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            SampleImageView(name: image.asset, height: 96)
                            Text(image.prompt)
                                .font(theme.fonts.caption)
                                .foregroundStyle(theme.textSecondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Text("seed \(image.seed) · \(image.steps) steps")
                                .font(theme.fonts.captionMono)
                                .foregroundStyle(theme.textTertiary)
                        }
                        .padding(7)
                        .background(
                            theme.cardBackground,
                            in: RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: theme.corners.control, style: .continuous)
                                .strokeBorder(
                                    features.selectedImageID == image.id ? theme.accent.opacity(0.85) : theme.chromeBorder,
                                    lineWidth: features.selectedImageID == image.id ? 1.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(12)
        .background(
            theme.cardBackground.opacity(theme.isLit ? 0.78 : 1),
            in: RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
        )
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                .strokeBorder(theme.chromeBorder, lineWidth: 1)
        )
    }

    private func detailCard(_ image: GalleryImage) -> some View {
        InspectorCard("Selected") {
            if pageWidth < 640 {
                VStack(alignment: .leading, spacing: 12) {
                    SampleImageView(name: image.asset, height: 210, corner: theme.corners.card)
                    detailInfo(image)
                }
            } else {
                HStack(alignment: .top, spacing: 14) {
                    SampleImageView(name: image.asset, height: 210, corner: theme.corners.card)
                        .frame(width: 330)
                    detailInfo(image)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func detailInfo(_ image: GalleryImage) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(image.prompt)
                .font(theme.fonts.sectionTitle)
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text("\(image.style) · \(image.aspect) · \(image.steps) steps")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
            MetricRow(label: "Seed", value: "\(image.seed)")
            if !image.negative.isEmpty {
                MetricRow(label: "Negative", value: image.negative)
            }
            MetricRow(label: "Created", value: image.createdAt.formatted(date: .abbreviated, time: .shortened))
            MetricRow(label: "Asset", value: "\(image.asset).jpg")
            HStack(spacing: 8) {
                Button("Use as reference") {
                    store.draft = "Use the attached cold-light image (seed \(image.seed)) as the reference for the next direction."
                    store.page = .chat
                }
                Button("Show in Preview") {
                    store.previewVisible = true
                }
                Spacer()
            }
            .padding(.top, 2)
            Text("The file stays in the app bundle; nothing is added to your library.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
    }
}
