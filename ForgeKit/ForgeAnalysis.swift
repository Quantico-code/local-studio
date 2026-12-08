import CoreGraphics
import Foundation

public struct ForgePaletteEntry: Codable, Equatable, Sendable {
    public var color: ForgeColor
    public var weight: Double

    public init(color: ForgeColor, weight: Double) {
        self.color = color
        self.weight = weight
    }
}

/// What the pixels say. Everything here is measured from the rendered frame, so a
/// revision that only changes the prose cannot improve the score.
public struct ForgeFrameMetrics: Equatable, Sendable {
    public var coverage: Double
    public var aspect: Double
    public var edgeDensity: Double
    public var palette: [ForgePaletteEntry]
    public var width: Int
    public var height: Int
}

public enum ForgeImageAnalysis {
    /// 96×96 is enough to compare silhouettes and palettes, and small enough to run
    /// on every capture without a stall.
    public static let sampleSize = 96

    public static func analyze(_ image: CGImage) -> ForgeFrameMetrics {
        let size = sampleSize
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        var pixels = [UInt8](repeating: 0, count: size * size * 4)

        pixels.withUnsafeMutableBytes { buffer in
            guard let context = CGContext(
                data: buffer.baseAddress,
                width: size,
                height: size,
                bitsPerComponent: 8,
                bytesPerRow: size * 4,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return }
            context.interpolationQuality = .high
            context.clear(CGRect(x: 0, y: 0, width: size, height: size))
            context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
        }

        func alpha(_ x: Int, _ y: Int) -> Double {
            Double(pixels[(y * size + x) * 4 + 3]) / 255
        }

        func luma(_ x: Int, _ y: Int) -> Double {
            let offset = (y * size + x) * 4
            let a = max(1, Int(pixels[offset + 3]))
            let r = Double(pixels[offset]) / Double(a)
            let g = Double(pixels[offset + 1]) / Double(a)
            let b = Double(pixels[offset + 2]) / Double(a)
            return 0.2126 * r + 0.7152 * g + 0.0722 * b
        }

        var subjectCount = 0
        var minX = size
        var maxX = -1
        var minY = size
        var maxY = -1
        var buckets: [Int: (r: Double, g: Double, b: Double, count: Double)] = [:]

        for y in 0..<size {
            for x in 0..<size {
                guard alpha(x, y) >= 0.5 else { continue }
                subjectCount += 1
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)

                let offset = (y * size + x) * 4
                let a = Int(pixels[offset + 3])
                let r = Double(pixels[offset]) / Double(a)
                let g = Double(pixels[offset + 1]) / Double(a)
                let b = Double(pixels[offset + 2]) / Double(a)
                let key = (Int(r * 31) << 10) | (Int(g * 31) << 5) | Int(b * 31)
                let existing = buckets[key] ?? (0, 0, 0, 0)
                buckets[key] = (existing.r + r, existing.g + g, existing.b + b, existing.count + 1)
            }
        }

        let total = Double(size * size)
        let coverage = subjectCount > 0 ? Double(subjectCount) / total : 0
        let boxWidth = max(1, maxX - minX + 1)
        let boxHeight = max(1, maxY - minY + 1)
        let aspect = subjectCount > 0 ? Double(boxWidth) / Double(boxHeight) : 1

        var edges = 0
        if subjectCount > 0 {
            for y in 1..<size {
                for x in 1..<(size - 1) {
                    guard alpha(x, y) >= 0.5, alpha(x + 1, y) >= 0.5, alpha(x, y - 1) >= 0.5 else { continue }
                    let dx = luma(x + 1, y) - luma(x - 1, y)
                    let dy = luma(x, y + 1) - luma(x, y - 1)
                    if (abs(dx) + abs(dy)) * 0.5 > 0.055 {
                        edges += 1
                    }
                }
            }
        }
        let edgeDensity = subjectCount > 0 ? Double(edges) / Double(subjectCount) : 0

        let palette = buckets.values
            .map { entry -> ForgePaletteEntry in
                let count = max(1, entry.count)
                return ForgePaletteEntry(
                    color: ForgeColor(
                        red: entry.r / count,
                        green: entry.g / count,
                        blue: entry.b / count
                    ),
                    weight: count / Double(max(1, subjectCount))
                )
            }
            .sorted { $0.weight > $1.weight }
            .prefix(5)

        return ForgeFrameMetrics(
            coverage: coverage,
            aspect: aspect,
            edgeDensity: edgeDensity,
            palette: Array(palette),
            width: image.width,
            height: image.height
        )
    }

    public static func analyzeFile(_ url: URL) -> ForgeFrameMetrics? {
        guard let image = ForgeRender.loadImage(url) else { return nil }
        return analyze(image)
    }

    /// Symmetric weighted nearest-colour distance between two palettes.
    public static func paletteDistance(
        _ lhs: [ForgePaletteEntry],
        _ rhs: [ForgePaletteEntry]
    ) -> Double {
        guard !lhs.isEmpty, !rhs.isEmpty else { return 1 }
        func oneWay(_ from: [ForgePaletteEntry], _ to: [ForgePaletteEntry]) -> Double {
            var total = 0.0
            var weightSum = 0.0
            for entry in from {
                let nearest = to.map { entry.color.distance(to: $0.color) }.min() ?? 1
                total += nearest * entry.weight
                weightSum += entry.weight
            }
            return weightSum > 0 ? total / weightSum : 1
        }
        return ForgeMath.clamp((oneWay(lhs, rhs) + oneWay(rhs, lhs)) * 0.5)
    }
}
