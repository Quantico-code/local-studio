import SwiftUI

/// A projected wireframe terrain. Every frame is a pure function of the view
/// angles and the timeline date, so resizing never reshuffles the mesh.
struct MeshCanvas: View {
    @Environment(\.studioTheme) private var theme
    let yaw: Double
    let pitch: Double
    let zoom: Double
    let material: String
    let autoOrbit: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !autoOrbit)) { timeline in
            Canvas(rendersAsynchronously: true) { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                draw(into: &context, size: size, time: autoOrbit ? time : 0)
            }
        }
    }

    private func draw(into context: inout GraphicsContext, size: CGSize, time: Double) {
        guard size.width > 20, size.height > 20 else { return }
        let tint = RidgeBlockout.color(for: material, theme: theme)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .radialGradient(
                Gradient(colors: [tint.opacity(0.10), .clear]),
                center: CGPoint(x: size.width * 0.5, y: size.height * 0.52),
                startRadius: 0,
                endRadius: max(size.width, size.height) * 0.62
            )
        )

        let columns = RidgeBlockout.columns
        let rows = RidgeBlockout.rows
        let angleY = yaw + time * 0.12
        let scale = min(size.width, size.height) * 1.25 * zoom
        var projected: [[CGPoint]] = []
        var depths: [[Double]] = []
        projected.reserveCapacity(rows + 1)
        depths.reserveCapacity(rows + 1)

        for row in 0...rows {
            var points: [CGPoint] = []
            var rowDepths: [Double] = []
            for column in 0...columns {
                let x = RidgeBlockout.x(column: column)
                let z = RidgeBlockout.z(row: row)
                let height = RidgeBlockout.height(x: x, z: z)
                let rotatedX = x * cos(angleY) - z * sin(angleY)
                let rotatedZ = x * sin(angleY) + z * cos(angleY)
                let rotatedY = height * cos(pitch) - rotatedZ * sin(pitch)
                let depth = height * sin(pitch) + rotatedZ * cos(pitch)
                let divisor = 5.2 + depth
                points.append(
                    CGPoint(
                        x: size.width * 0.5 + rotatedX * scale / divisor,
                        y: size.height * 0.58 - rotatedY * scale / divisor
                    )
                )
                rowDepths.append(depth)
            }
            projected.append(points)
            depths.append(rowDepths)
        }

        var cells: [(points: [CGPoint], depth: Double, height: Double)] = []
        for row in 0..<rows {
            for column in 0..<columns {
                let a = projected[row][column]
                let b = projected[row][column + 1]
                let c = projected[row + 1][column + 1]
                let d = projected[row + 1][column]
                let height = RidgeBlockout.height(
                    x: RidgeBlockout.x(column: column) + RidgeBlockout.width / Double(columns) * 0.5,
                    z: RidgeBlockout.z(row: row) + RidgeBlockout.depth / Double(rows) * 0.5
                )
                let depth = (depths[row][column] + depths[row + 1][column + 1]) * 0.5
                cells.append(([a, b, c, d], depth, height))
            }
        }
        cells.sort { $0.depth > $1.depth }

        for cell in cells {
            var path = Path()
            path.addLines(cell.points)
            path.closeSubpath()
            let haze = min(0.20, max(0.02, (cell.height + 0.2) * 0.16))
            context.fill(path, with: .color(tint.opacity(haze)))
            context.stroke(
                path,
                with: .color(tint.opacity(0.26 + cell.height * 0.28)),
                lineWidth: 0.6
            )
        }

        // A small figure standing on the crest, matching the title-screen brief.
        let crestX = 0.0
        let crestZ = 0.25
        let crestHeight = RidgeBlockout.height(x: crestX, z: crestZ)
        let rotatedX = crestX * cos(angleY) - crestZ * sin(angleY)
        let rotatedZ = crestX * sin(angleY) + crestZ * cos(angleY)
        let rotatedY = crestHeight * cos(pitch) - rotatedZ * sin(pitch)
        let depth = crestHeight * sin(pitch) + rotatedZ * cos(pitch)
        let divisor = 5.2 + depth
        let crest = CGPoint(
            x: size.width * 0.5 + rotatedX * scale / divisor,
            y: size.height * 0.58 - rotatedY * scale / divisor
        )
        let figureBase = CGPoint(x: crest.x, y: crest.y - 1)
        var figure = Path()
        figure.move(to: figureBase)
        figure.addLine(to: CGPoint(x: figureBase.x, y: figureBase.y - 8))
        context.stroke(figure, with: .color(theme.textPrimary.opacity(0.60)), lineWidth: 1.6)
        context.fill(
            Path(ellipseIn: CGRect(x: figureBase.x - 1.8, y: figureBase.y - 12, width: 3.6, height: 3.6)),
            with: .color(theme.textPrimary.opacity(0.70))
        )
    }
}
