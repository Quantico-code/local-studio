import SwiftUI

struct PreviewPanel: View {
    @Environment(\.studioTheme) private var theme
    @EnvironmentObject private var store: PreviewStore
    @EnvironmentObject private var features: FeatureStore

    private var image: GalleryImage? {
        store.page == .image ? features.selectedImage : nil
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text("Preview")
                    .font(theme.fonts.bodyMedium)
                    .foregroundStyle(theme.textPrimary)
                Spacer(minLength: 4)
                Text(image == nil ? "Empty" : "Image")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Divider().overlay(theme.hairline)

            if let image {
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        SampleImageView(name: image.asset, height: 180, corner: theme.corners.card)
                        Text(image.prompt)
                            .font(theme.fonts.captionMedium)
                            .foregroundStyle(theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        MetricRow(label: "Seed", value: "\(image.seed)")
                        MetricRow(label: "Steps", value: "\(image.steps)")
                        MetricRow(label: "Aspect", value: image.aspect)
                        MetricRow(label: "Style", value: image.style)
                        Text("A bundled sample still, shown at panel size.")
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textTertiary)
                    }
                    .padding(14)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(theme.textTertiary)
                    Text("Nothing to preview")
                        .font(theme.fonts.sectionTitle)
                        .foregroundStyle(theme.textPrimary)
                    Text("Select a still on the Image page and set it here. Video, 3D and model-written pages do not have a preview yet.")
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 300)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(20)
            }
        }
        .background(theme.panelBackground.opacity(theme.isLit ? 0.88 : 1))
    }
}
