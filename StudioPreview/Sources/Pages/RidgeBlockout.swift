import Foundation
import SwiftUI

/// One source for the 3D blockout. The Canvas viewport, the mesh counters and
/// the OBJ export all read the same grid, height field and material names, so a
/// change to the ridge cannot drift between what is drawn and what is written.
enum RidgeBlockout {
    static let columns = 16
    static let rows = 20
    static let minX = -1.6
    static let width = 3.2
    static let minZ = -2.0
    static let depth = 4.0

    static var vertexCount: Int { (columns + 1) * (rows + 1) }
    static var triangleCount: Int { columns * rows * 2 }

    static let materialNames = ["Glacial stone", "Frost", "Aurora glass", "Neon wire"]

    static func x(column: Int) -> Double {
        minX + width * Double(column) / Double(columns)
    }

    static func z(row: Int) -> Double {
        minZ + depth * Double(row) / Double(rows)
    }

    static func height(x: Double, z: Double) -> Double {
        0.55 * exp(-pow(x * 1.1, 2))
            + 0.18 * sin(z * 2.3 + x * 1.4) * exp(-abs(x))
            + 0.08 * cos(z * 3.1)
    }

    static func color(for material: String, theme: Theme) -> Color {
        switch material {
        case "Frost": return Color(studioHex: 0xDFF6FF)
        case "Aurora glass": return Brand.mint
        case "Neon wire": return Brand.magenta
        default: return theme.accent
        }
    }
}
