import SwiftUI

#if canImport(LocalStudioCore)
import LocalStudioCore
#endif

/// Freebuff's side of the brief: the pitch, the art direction, and the material and
/// texture decisions that both the build and the review are held to.
struct ForgeIdeaCard: View {
    @ObservedObject var forge: ForgeRunStore
    @Environment(\.studioTheme) private var theme

    private var direction: ForgeDirection { forge.run.direction }

    private var budgetRange: String {
        let budgets = direction.assets.map(\.budget)
        guard let low = budgets.min(), let high = budgets.max() else { return "—" }
        return low == high ? "\(low) tris" : "\(low)–\(high) tris"
    }

    var body: some View {
        InspectorCard("Direction · \(direction.title)") {
            HStack(alignment: .top, spacing: theme.spacing.md) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(direction.pitch)
                        .font(theme.fonts.body)
                        .foregroundStyle(theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(alignment: .top, spacing: 7) {
                        Rectangle()
                            .fill(theme.accent.opacity(0.5))
                            .frame(width: 2)
                        Text(direction.artDirection)
                            .font(theme.fonts.caption)
                            .foregroundStyle(theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 4) {
                    ForgeKeyValue(label: "Rounds", value: "\(direction.roundCount)")
                    ForgeKeyValue(label: "Assets", value: "\(direction.assets.count)")
                    ForgeKeyValue(label: "Budget", value: budgetRange)
                    ForgeKeyValue(label: "Loop limit", value: "3 attempts")
                    ForgeKeyValue(label: "Director", value: "Freebuff")
                    ForgeKeyValue(label: "Builder", value: "Qwen 4")
                }
                .frame(width: 168)
            }

            Divider().overlay(theme.hairline).padding(.vertical, 2)

            HStack(alignment: .top, spacing: 6) {
                ForgeSectionLabel("Materials & textures")
                Spacer()
                Text("decided before any asset is built")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 236), spacing: 6)], alignment: .leading, spacing: 6) {
                ForEach(direction.materials) { material in
                    materialTile(material)
                }
            }

            HStack(spacing: 6) {
                ForEach(direction.palette, id: \.hex) { color in
                    Circle()
                        .fill(forgeColor(color))
                        .frame(width: 11, height: 11)
                        .overlay(Circle().strokeBorder(theme.hairline, lineWidth: 1))
                        .help(color.css)
                }
                Spacer(minLength: 6)
                Text("Palette locked to the sheet")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
            }
            .padding(.top, 2)
        }
    }

    private func materialTile(_ material: ForgeMaterial) -> some View {
        HStack(alignment: .top, spacing: 7) {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(forgeColor(material.color))
                .frame(width: 26, height: 26)
                .overlay(
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .strokeBorder(theme.hairline, lineWidth: 1)
                )

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(material.name)
                        .font(theme.fonts.captionMedium)
                        .foregroundStyle(theme.textPrimary)
                        .lineLimit(1)
                    Spacer(minLength: 2)
                    Text(material.color.css)
                        .font(theme.fonts.captionMono)
                        .foregroundStyle(theme.textTertiary)
                }
                Text("\(material.role.title) · \(material.finish.title) · rough \(String(format: "%.2f", material.finish.roughness))")
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textTertiary)
                    .lineLimit(1)
                Text(material.texture.recipe)
                    .font(.system(size: 9))
                    .foregroundStyle(theme.textSecondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(material.texture.summary)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(theme.textTertiary)
            }
        }
        .padding(7)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.fieldBackground.opacity(0.65), in: RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: theme.corners.badge, style: .continuous)
                .strokeBorder(theme.hairline, lineWidth: 1)
        )
    }
}
