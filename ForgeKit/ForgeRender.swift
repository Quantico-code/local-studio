import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

/// A capture request. The reference frame and the review captures use the same
/// style and lighting rig, so a difference in the numbers means a difference in
/// the object, not in the camera.
public struct ForgeRenderStyle: Sendable {
    public var width: Int
    public var height: Int
    public var yaw: Double
    public var pitch: Double
    public var zoom: Double
    public var wireframe: Bool

    public init(
        width: Int = 420,
        height: Int = 420,
        yaw: Double = 0.62,
        pitch: Double = 0.3,
        zoom: Double = 1,
        wireframe: Bool = false
    ) {
        self.width = width
        self.height = height
        self.yaw = yaw
        self.pitch = pitch
        self.zoom = zoom
        self.wireframe = wireframe
    }

    public static let hero = ForgeRenderStyle()

    public static let front = ForgeRenderStyle(yaw: 0, pitch: 0.1)
    public static let side = ForgeRenderStyle(yaw: 1.5708, pitch: 0.1)
    public static let detail = ForgeRenderStyle(yaw: 0.36, pitch: 0.55, zoom: 1.6)
}

public enum ForgeRender {
    public static let captures: [(label: String, caption: String, style: ForgeRenderStyle)] = [
        ("Hero 3/4", "Reads the silhouette and the trim band", .hero),
        ("Front", "Checks symmetry and the cap", .front),
        ("Side", "Checks depth and the plinth step", .side),
        ("Detail", "Checks the trim seam at close range", .detail),
        ("Wireframe", "Shows the proxy topology behind the shading", ForgeRenderStyle(yaw: 0.62, pitch: 0.3, wireframe: true))
    ]

    /// Painter's-algorithm software render. It runs headless on any Mac, needs no
    /// GPU or installed engine, and is deterministic for a given mesh and style.
    public static func image(
        mesh: ForgeMesh,
        materials: [ForgeMaterial],
        style: ForgeRenderStyle
    ) -> CGImage? {
        let width = max(32, style.width)
        let height = max(32, style.height)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.setAllowsAntialiasing(true)
        context.setShouldAntialias(true)
        context.clear(CGRect(x: 0, y: 0, width: width, height: height))

        let size = mesh.size
        let extent = max(0.001, max(size.x, size.y, size.z))
        let scale = CGFloat(min(width, height)) * 0.80 / CGFloat(extent) * CGFloat(style.zoom)
        let center = mesh.center
        let cosYaw = cos(style.yaw)
        let sinYaw = sin(style.yaw)
        let cosPitch = cos(style.pitch)
        let sinPitch = sin(style.pitch)

        func project(_ vertex: ForgeVector) -> (point: CGPoint, depth: Double) {
            let x = vertex.x - center.x
            let y = vertex.y - center.y
            let z = vertex.z - center.z
            let x1 = x * cosYaw - z * sinYaw
            let z1 = x * sinYaw + z * cosYaw
            let y2 = y * cosPitch - z1 * sinPitch
            let z2 = y * sinPitch + z1 * cosPitch
            let perspective = 1 + z2 * 0.12 / extent
            let point = CGPoint(
                x: CGFloat(width) * 0.5 + CGFloat(x1 * Double(scale)) * CGFloat(perspective),
                y: CGFloat(height) * 0.5 + CGFloat(y2 * Double(scale)) * CGFloat(perspective)
            )
            return (point, z2)
        }

        func rotate(_ vector: ForgeVector) -> ForgeVector {
            let x1 = vector.x * cosYaw - vector.z * sinYaw
            let z1 = vector.x * sinYaw + vector.z * cosYaw
            let y2 = vector.y * cosPitch - z1 * sinPitch
            let z2 = vector.y * sinPitch + z1 * cosPitch
            return ForgeVector(x1, y2, z2)
        }

        let projected = mesh.vertices.map(project)
        let light = ForgeVector(-0.46, 0.72, 0.52).normalized
        let half = (light + ForgeVector(0, 0, 1)).normalized

        // Area-weighted vertex normals keep the flat faces crisp while stopping
        // each triangle strip from flipping to a different shade.
        var vertexNormals = [ForgeVector](repeating: .zero, count: mesh.vertices.count)
        for triangle in mesh.triangles {
            let a = mesh.vertices[triangle.a]
            let b = mesh.vertices[triangle.b]
            let c = mesh.vertices[triangle.c]
            let normal = (b - a).cross(c - a)
            vertexNormals[triangle.a] = vertexNormals[triangle.a] + normal
            vertexNormals[triangle.b] = vertexNormals[triangle.b] + normal
            vertexNormals[triangle.c] = vertexNormals[triangle.c] + normal
        }
        let smoothed = vertexNormals.map(\.normalized)

        struct Face {
            var points: [CGPoint]
            var depth: Double
            var color: CGColor
        }

        var faces: [Face] = []
        faces.reserveCapacity(mesh.triangles.count)

        for triangle in mesh.triangles {
            guard mesh.vertices.indices.contains(triangle.a),
                  mesh.vertices.indices.contains(triangle.b),
                  mesh.vertices.indices.contains(triangle.c) else { continue }
            let a = mesh.vertices[triangle.a]
            let b = mesh.vertices[triangle.b]
            let c = mesh.vertices[triangle.c]
            let faceNormal = (b - a).cross(c - a).normalized
            if faceNormal.length == 0 { continue }
            let average: ForgeVector = smoothed[triangle.a] + smoothed[triangle.b] + smoothed[triangle.c]
            var normal = average.length > 0.0001 ? average.normalized : faceNormal
            let viewNormal = rotate(normal)
            if viewNormal.z < 0 { normal = normal * -1 }
            let rotated = rotate(normal)

            let material = materials.indices.contains(triangle.material) ? materials[triangle.material] : nil
            let base = material?.color ?? ForgeColor(hex: 0x9AA4AD)
            let finish = material?.finish ?? .rough
            let diffuse = max(0, rotated.dot(light))
            let rim = pow(max(0, 1 - abs(rotated.z)), 2)
            let gloss = pow(max(0, rotated.dot(half)), finish == .rough ? 8 : 28)
            let ambient = finish == .glass ? 0.44 : 0.36
            let key = 0.60
            let specular = gloss * (finish == .metal ? 0.28 : 0.08)
            var red = base.red * (ambient + key * diffuse) + specular + rim * 0.12
            var green = base.green * (ambient + key * diffuse) + specular + rim * 0.14
            var blue = base.blue * (ambient + key * diffuse) + specular + rim * 0.16
            if finish == .glass {
                red += 0.10
                green += 0.16
                blue += 0.18
            }
            red = ForgeMath.clamp(red)
            green = ForgeMath.clamp(green)
            blue = ForgeMath.clamp(blue)
            let alpha = finish == .glass ? 0.86 : 1
            let color = CGColor(srgbRed: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha))

            let points = [projected[triangle.a].point, projected[triangle.b].point, projected[triangle.c].point]
            let depth = (projected[triangle.a].depth + projected[triangle.b].depth + projected[triangle.c].depth) / 3
            faces.append(Face(points: points, depth: depth, color: color))
        }

        faces.sort { $0.depth < $1.depth }

        for face in faces {
            let path = CGMutablePath()
            path.addLines(between: face.points)
            path.closeSubpath()
            context.addPath(path)
            context.setFillColor(face.color)
            context.setStrokeColor(face.color)
            context.setLineWidth(0.8)
            context.drawPath(using: .fillStroke)
        }

        if style.wireframe {
            context.setStrokeColor(CGColor(srgbRed: 0.86, green: 0.96, blue: 1, alpha: 0.22))
            context.setLineWidth(0.6)
            for face in faces {
                context.addLines(between: face.points)
                context.closePath()
            }
            context.strokePath()
        }

        return context.makeImage()
    }

    public static func writePNG(_ image: CGImage, to url: URL) -> Bool {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
        } catch {
            return false
        }
        guard let destination = CGImageDestinationCreateWithURL(
            url as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else { return false }
        CGImageDestinationAddImage(destination, image, nil)
        return CGImageDestinationFinalize(destination)
    }

    public static func loadImage(_ url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    /// Three tiles, one per visible material, drawn from the recipe's palette with
    /// deterministic grain. It is a study, not a bake; the caption says so.
    public static func textureSheet(materials: [ForgeMaterial], tile: Int = 116, padding: Int = 10) -> CGImage? {
        let picked = materials.filter { $0.role != .trim } + materials.filter { $0.role == .trim }
        guard !picked.isEmpty else { return nil }
        let width = padding + picked.count * (tile + padding)
        let height = tile + padding * 2
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(srgbRed: 0.06, green: 0.07, blue: 0.09, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        context.setAllowsAntialiasing(false)

        for (index, material) in picked.enumerated() {
            let originX = padding + index * (tile + padding)
            var random = ForgeRandom(seed: UInt64(bitPattern: Int64(material.color.hex)) &+ UInt64(index) * 97)
            let base = material.color
            let fleck = base.adjusted(brightness: 1.22, saturation: 0.85)
            let shadow = base.adjusted(brightness: 0.62, saturation: 1.05)
            for y in stride(from: 0, to: tile, by: 2) {
                for x in stride(from: 0, to: tile, by: 2) {
                    let grain = random.unit()
                    let wave = sin(Double(x) * 0.09 + Double(y) * 0.045 + grain * 2.2)
                    var color = base
                    if grain > 0.86 {
                        color = fleck.mixed(with: base, amount: 0.35)
                    } else if grain < 0.14 {
                        color = shadow
                    } else {
                        color = base.mixed(with: shadow, amount: 0.08 + 0.10 * max(0, wave))
                    }
                    context.setFillColor(CGColor(
                        srgbRed: CGFloat(color.red),
                        green: CGFloat(color.green),
                        blue: CGFloat(color.blue),
                        alpha: 1
                    ))
                    context.fill(CGRect(x: CGFloat(originX + x), y: CGFloat(padding + y), width: 2, height: 2))
                }
            }
            context.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.14))
            context.setLineWidth(1)
            context.stroke(CGRect(
                x: CGFloat(originX) + 0.5,
                y: CGFloat(padding) + 0.5,
                width: CGFloat(tile) - 1,
                height: CGFloat(tile) - 1
            ))
        }
        return context.makeImage()
    }

    /// A 2×2 contact sheet of accepted hero frames, written when a run finishes.
    public static func contactSheet(paths: [String], tile: Int = 280, padding: Int = 14) -> CGImage? {
        let images = paths.compactMap { path -> CGImage? in
            ForgeRender.loadImage(URL(fileURLWithPath: path))
        }
        guard !images.isEmpty else { return nil }
        let columns = 2
        let rows = (images.count + columns - 1) / columns
        let width = padding + columns * (tile + padding)
        let height = padding + rows * (tile + padding)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.setFillColor(CGColor(srgbRed: 0.055, green: 0.066, blue: 0.082, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
        context.interpolationQuality = .high
        for (index, image) in images.enumerated() {
            let column = index % columns
            let row = index / columns
            let x = CGFloat(padding + column * (tile + padding))
            let y = CGFloat(height - padding - tile - row * (tile + padding))
            context.setFillColor(CGColor(srgbRed: 0.11, green: 0.13, blue: 0.16, alpha: 1))
            context.fill(CGRect(x: x, y: y, width: CGFloat(tile), height: CGFloat(tile)))
            context.draw(image, in: CGRect(x: x, y: y, width: CGFloat(tile), height: CGFloat(tile)))
            context.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.10))
            context.setLineWidth(1)
            context.stroke(CGRect(x: x + 0.5, y: y + 0.5, width: CGFloat(tile) - 1, height: CGFloat(tile) - 1))
        }
        return context.makeImage()
    }
}
