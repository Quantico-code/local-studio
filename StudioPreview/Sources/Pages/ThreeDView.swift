import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ThreeDView: View {
    @EnvironmentObject private var features: FeatureStore
    @EnvironmentObject private var xenon: XenonStore
    @Environment(\.studioTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var exportMessage: String?
    @State private var pageWidth: CGFloat = 900

    private let materials = RidgeBlockout.materialNames

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: theme.spacing.md) {
                header
                XenonPipelineCard()
                if pageWidth < 700 {
                    VStack(spacing: theme.spacing.md) {
                        sceneCard
                        viewCard
                        blenderCard
                    }
                } else {
                    HStack(alignment: .top, spacing: theme.spacing.md) {
                        sceneCard
                        VStack(spacing: theme.spacing.md) {
                            viewCard
                            blenderCard
                        }
                        .frame(width: 268)
                    }
                }
                HStack(alignment: .top, spacing: theme.spacing.md) {
                    meshStats
                    exportCard
                }
                Text("The viewport is a real-time wireframe drawn with Canvas and the material colours are the shell's, not a render. The full app's Blender link is not implemented; the status here is a local simulation.")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(theme.spacing.lg)
            .frame(maxWidth: 1_100, alignment: .leading)
            .measurePageWidth(into: $pageWidth)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.contentBackground)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("3D")
                    .font(theme.fonts.pageTitle)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text(features.blenderState == "Disconnected" ? "Blender not connected" : "Waiting for Blender")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(theme.cardBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(theme.cardBorder, lineWidth: 1))
            }
            Text("Block the shape before spending polygons. Orbit the ridge, choose a material and keep the budget visible.")
                .font(theme.fonts.body)
                .foregroundStyle(theme.textSecondary)
        }
    }

    private var sceneCard: some View {
        InspectorCard("Viewport · ridge blockout") {
            MeshCanvas(
                yaw: features.meshYaw,
                pitch: features.meshPitch,
                zoom: features.meshZoom,
                material: features.meshMaterial,
                autoOrbit: features.autoOrbit && !reduceMotion
            )
            .frame(height: 380)
            .background(
                LinearGradient(
                    colors: [theme.background, theme.panelBackground],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .clipShape(RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: theme.corners.card, style: .continuous)
                    .strokeBorder(theme.cardBorder, lineWidth: 1)
            )

            HStack(spacing: 8) {
                Label("\(features.meshMaterial)", systemImage: "cube.transparent")
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textSecondary)
                Spacer()
                Text("\(RidgeBlockout.vertexCount) verts · \(RidgeBlockout.triangleCount) tris")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
                if reduceMotion {
                    Text("Reduce Motion: still")
                        .font(theme.fonts.caption)
                        .foregroundStyle(theme.textTertiary)
                }
            }
        }
    }

    private var viewCard: some View {
        InspectorCard("View") {
            Toggle("Auto-orbit", isOn: $features.autoOrbit)
                .font(theme.fonts.caption)

            slider("Yaw", value: $features.meshYaw, range: -3.14...3.14)
            slider("Pitch", value: $features.meshPitch, range: -1.2...0.4)
            slider("Zoom", value: $features.meshZoom, range: 0.6...1.8)

            Divider().overlay(theme.hairline)
            Text("MATERIAL")
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(theme.textTertiary)
            ForEach(materials, id: \.self) { material in
                Button {
                    features.meshMaterial = material
                } label: {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(color(for: material))
                            .frame(width: 8, height: 8)
                            .shadow(color: color(for: material).opacity(0.6), radius: 3)
                        Text(material)
                            .font(theme.fonts.caption)
                            .foregroundStyle(features.meshMaterial == material ? theme.textPrimary : theme.textSecondary)
                        Spacer()
                        if features.meshMaterial == material {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(theme.accent)
                        }
                    }
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            Button("Reset view") {
                features.meshYaw = 0.6
                features.meshPitch = -0.35
                features.meshZoom = 1.0
            }
            .controlSize(.small)
        }
    }

    private var blenderCard: some View {
        InspectorCard("Blender link") {
            HStack(spacing: 7) {
                Circle()
                    .fill(features.blenderState == "Disconnected" ? theme.textTertiary : theme.warning)
                    .frame(width: 6, height: 6)
                Text(features.blenderState)
                    .font(theme.fonts.captionMedium)
                    .foregroundStyle(theme.textPrimary)
                Spacer()
                Text("127.0.0.1")
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textTertiary)
            }
            Text("The real link opens a local socket only after you approve it in Blender. This button only changes the sample status; no socket is opened.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Button(features.blenderState == "Disconnected" ? "Try link…" : "Cancel link") {
                features.blenderState = features.blenderState == "Disconnected" ? "Waiting for Blender" : "Disconnected"
            }
            .controlSize(.small)
        }
    }

    private var meshStats: some View {
        InspectorCard("Mesh") {
            MetricRow(label: "Vertices", value: "\(RidgeBlockout.vertexCount)", source: .measured)
            MetricRow(label: "Triangles", value: "\(RidgeBlockout.triangleCount)", source: .measured)
            MetricRow(label: "Material", value: features.meshMaterial)
            MetricRow(label: "UV sets", value: "0")
            MetricRow(label: "Bounds", value: "3.2 × 0.8 × 4.0 m", source: .estimated)
            MetricRow(label: "Budget", value: "\(RidgeBlockout.triangleCount) / 32,000 tris", source: .measured)
            Text("The grid is 16 × 20 quads, so the export and the viewport describe the same blockout.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var exportCard: some View {
        InspectorCard("Export") {
            Text("Write the blockout as a Wavefront OBJ you can open anywhere.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Export OBJ…") { exportOBJ() }
            if let exportMessage {
                Text(exportMessage)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button("Send to Blender") {}
                .disabled(true)
                .help("Needs the Blender link, which is not implemented in the shell.")
            Text("Export writes the same \(RidgeBlockout.vertexCount)-vertex ridge the viewport draws.")
                .font(theme.fonts.caption)
                .foregroundStyle(theme.textTertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private func slider(_ label: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack {
                Text(label)
                    .font(theme.fonts.caption)
                    .foregroundStyle(theme.textTertiary)
                Spacer()
                Text(String(format: "%.2f", value.wrappedValue))
                    .font(theme.fonts.captionMono)
                    .foregroundStyle(theme.textSecondary)
            }
            Slider(value: value, in: range)
                .tint(theme.accent)
        }
    }

    private func color(for material: String) -> Color {
        RidgeBlockout.color(for: material, theme: theme)
    }

    private func exportOBJ() {
        let panel = NSSavePanel()
        panel.title = "Export ridge blockout"
        panel.nameFieldStringValue = "ridge-blockout.obj"
        panel.allowedContentTypes = [UTType(filenameExtension: "obj") ?? .data]
        guard panel.runModal() == .OK, let url = panel.url else { return }
        var lines = ["# Local Studio Shell · sample ridge blockout", "o ridge"]
        let columns = RidgeBlockout.columns
        let rows = RidgeBlockout.rows
        for row in 0...rows {
            for column in 0...columns {
                let x = RidgeBlockout.x(column: column)
                let z = RidgeBlockout.z(row: row)
                let y = RidgeBlockout.height(x: x, z: z)
                lines.append("v \(String(format: "%.4f", x)) \(String(format: "%.4f", y)) \(String(format: "%.4f", z))")
            }
        }
        for row in 0..<rows {
            for column in 0..<columns {
                let a = row * (columns + 1) + column + 1
                let b = a + 1
                let c = a + columns + 2
                let d = a + columns + 1
                lines.append("f \(a) \(b) \(c)")
                lines.append("f \(a) \(c) \(d)")
            }
        }
        do {
            try lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
            exportMessage = "Exported \(url.lastPathComponent)"
        } catch {
            exportMessage = "Could not write the file: \(error.localizedDescription)"
        }
    }
}
