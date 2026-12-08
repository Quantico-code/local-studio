import Foundation

/// A small closed-ish mesh built from the form, plus the exact triangle list the
/// renderer draws. The proxy is the thing in the captures: if a revision changes
/// the form, the silhouette and the numbers change with it.
public struct ForgeMesh: Sendable {
    public struct Triangle: Sendable {
        public var a: Int
        public var b: Int
        public var c: Int
        public var material: Int

        public init(a: Int, b: Int, c: Int, material: Int) {
            self.a = a
            self.b = b
            self.c = c
            self.material = material
        }
    }

    public var vertices: [ForgeVector]
    public var triangles: [Triangle]
    public var minBounds: ForgeVector
    public var maxBounds: ForgeVector

    public var triangleCount: Int { triangles.count }
    public var vertexCount: Int { vertices.count }
    public var size: ForgeVector { maxBounds - minBounds }
    public var center: ForgeVector {
        ForgeVector(
            (minBounds.x + maxBounds.x) * 0.5,
            (minBounds.y + maxBounds.y) * 0.5,
            (minBounds.z + maxBounds.z) * 0.5
        )
    }

    /// Wavefront OBJ, one material per face group. Written by the mesh step so the
    /// proxy can be opened outside the app, the same way the 3D page exports.
    public func objText(name: String, materials: [ForgeMaterial]) -> String {
        var lines: [String] = ["# Forge preview proxy", "o \(name.replacingOccurrences(of: " ", with: "_"))"]
        lines.reserveCapacity(vertices.count + triangles.count + materials.count + 8)
        for vertex in vertices {
            lines.append(String(format: "v %.6f %.6f %.6f", vertex.x, vertex.y, vertex.z))
        }
        var current = -1
        for triangle in triangles {
            if triangle.material != current {
                current = triangle.material
                let material = materials.indices.contains(current) ? materials[current] : nil
                lines.append("usemtl \(material?.id ?? "body")")
            }
            lines.append("f \(triangle.a + 1) \(triangle.b + 1) \(triangle.c + 1)")
        }
        return lines.joined(separator: "\n") + "\n"
    }
}

public enum ForgeGeometry {
    /// The proxy is intentionally low-poly: it is a preview of the brief, not the
    /// final Trellis output, and the distance between the two is labelled in the UI.
    public static func mesh(for form: ForgeForm, materials: [ForgeMaterial]) -> ForgeMesh {
        let shape = form.clamped
        let bodyIndex = materialIndex(.body, materials)
        let trim = materialIndex(.trim, materials)
        let glass = materialIndex(.glass, materials)
        let plinthMaterial = materialIndex(.plinth, materials)
        let plinthIndex: Int? = shape.profile == .plinth ? plinthMaterial : (shape.plinth > 0.02 ? plinthMaterial : nil)

        var rings: [Ring] = []
        let bodyStart = shape.plinth > 0.02 ? shape.plinth : 0
        if shape.plinth > 0.02 {
            let base = radius(at: bodyStart, form: shape)
            rings.append(Ring(t: 0, radius: base * 1.38, material: plinthIndex))
            rings.append(Ring(t: shape.plinth * 0.82, radius: base * 1.42, material: plinthIndex))
            rings.append(Ring(t: shape.plinth * 0.995, radius: base * 1.38, material: plinthIndex))
        }

        var heights = Set<Double>()
        let steps = 14
        for index in 0...steps {
            let t = bodyStart + (1 - bodyStart) * Double(index) / Double(steps)
            heights.insert(rounded(t))
        }
        let band = 0.028
        heights.insert(rounded(shape.trim - band))
        heights.insert(rounded(shape.trim + band))
        if shape.profile == .lantern {
            heights.insert(rounded(0.40))
            heights.insert(rounded(0.58))
        }
        heights.insert(rounded(0.998))

        for t in heights.sorted() where t >= bodyStart && t <= 1 {
            let override = materialOverride(
                t: t,
                form: shape,
                trim: trim,
                glass: glass,
                plinth: plinthMaterial
            )
            let isFirstBodyRing = abs(t - bodyStart) < 0.001 && shape.plinth > 0.02
            rings.append(
                Ring(
                    t: t,
                    radius: radius(at: t, form: shape),
                    material: override ?? (isFirstBodyRing ? plinthIndex : (shape.profile == .plinth ? plinthMaterial : nil))
                )
            )
        }

        var vertices: [ForgeVector] = []
        let facets = max(5, shape.facets)
        let phase = 0.22 + Double(shape.seed % 13) * 0.031

        for ring in rings {
            for facet in 0..<facets {
                let angle = 2 * Double.pi * Double(facet) / Double(facets) + phase
                // A per-facet cut, constant up the object: the silhouette keeps a
                // hand-carved irregularity without wobbling between rings.
                let jitter = 1 + 0.010 * sin(Double(facet) * 2.399 + Double(shape.seed % 19) * 0.37)
                let x = cos(angle) * ring.radius * jitter
                let z = sin(angle) * ring.radius * jitter
                vertices.append(ForgeVector(x, ring.t * shape.height, z))
            }
        }

        var triangles: [ForgeMesh.Triangle] = []
        if rings.count > 1 {
            for ringIndex in 0..<(rings.count - 1) {
                let lower = ringIndex * facets
                let upper = (ringIndex + 1) * facets
                let material = rings[ringIndex + 1].material ?? bodyIndex
                for facet in 0..<facets {
                    let next = (facet + 1) % facets
                    triangles.append(.init(a: lower + facet, b: upper + facet, c: upper + next, material: material))
                    triangles.append(.init(a: lower + facet, b: upper + next, c: lower + next, material: material))
                }
            }
        }

        let topIndex = vertices.count
        if let last = rings.last {
            vertices.append(ForgeVector(0, last.t * shape.height, 0))
            let start = (rings.count - 1) * facets
            let material = last.material ?? (shape.profile == .plinth ? plinthMaterial : bodyIndex)
            for facet in 0..<facets {
                let next = (facet + 1) % facets
                triangles.append(.init(a: topIndex, b: start + next, c: start + facet, material: material))
            }
        }
        let bottomIndex = vertices.count
        vertices.append(ForgeVector(0, 0, 0))
        let bottomMaterial = rings.first?.material ?? bodyIndex
        for facet in 0..<facets {
            let next = (facet + 1) % facets
            triangles.append(.init(a: bottomIndex, b: facet, c: next, material: bottomMaterial))
        }

        var minBound = ForgeVector(0, 0, 0)
        var maxBound = ForgeVector(0, 0, 0)
        var first = true
        for vertex in vertices {
            if first {
                minBound = vertex
                maxBound = vertex
                first = false
            } else {
                minBound = ForgeVector(min(minBound.x, vertex.x), min(minBound.y, vertex.y), min(minBound.z, vertex.z))
                maxBound = ForgeVector(max(maxBound.x, vertex.x), max(maxBound.y, vertex.y), max(maxBound.z, vertex.z))
            }
        }

        return ForgeMesh(
            vertices: vertices,
            triangles: triangles,
            minBounds: minBound,
            maxBounds: maxBound
        )
    }

    // MARK: - Shape

    private struct Ring {
        var t: Double
        var radius: Double
        var material: Int?
    }

    private static func materialIndex(_ role: ForgeMaterialRole, _ materials: [ForgeMaterial]) -> Int {
        materials.firstIndex { $0.role == role } ?? 0
    }

    private static func rounded(_ value: Double) -> Double {
        (value * 1000).rounded() / 1000
    }

    private static func materialOverride(
        t: Double,
        form: ForgeForm,
        trim: Int,
        glass: Int,
        plinth: Int
    ) -> Int? {
        if form.profile == .plinth && t < 0.98 { return plinth }
        if t > form.trim - 0.028 && t <= form.trim + 0.028 { return trim }
        if form.profile == .lantern && t > 0.40 && t <= 0.58 { return glass }
        return nil
    }

    private static func controls(_ profile: ForgeProfile) -> [(Double, Double)] {
        switch profile {
        case .reliquary:
            return [(0, 1.12), (0.14, 1.02), (0.42, 0.84), (0.72, 0.92), (0.9, 1.0), (0.985, 0.88), (1, 0.82)]
        case .lantern:
            return [(0, 1.14), (0.08, 1.0), (0.3, 0.86), (0.42, 0.82), (0.58, 0.82), (0.72, 0.9), (0.9, 0.82), (1, 0.56)]
        case .shard:
            return [(0, 0.9), (0.1, 0.7), (0.45, 1.0), (0.7, 0.78), (0.88, 0.42), (1, 0.06)]
        case .plinth:
            return [(0, 1.12), (0.12, 1.2), (0.55, 1.16), (0.78, 1.08), (0.92, 1.05), (1, 1.0)]
        }
    }

    private static func radius(at t: Double, form: ForgeForm) -> Double {
        let points = controls(form.profile)
        var factor = points.last?.1 ?? 1
        for index in 0..<(points.count - 1) {
            let lower = points[index]
            let upper = points[index + 1]
            if t >= lower.0 && t <= upper.0 {
                let local = (t - lower.0) / max(0.0001, upper.0 - lower.0)
                factor = ForgeMath.lerp(lower.1, upper.1, ForgeMath.smoothstep(0, 1, local))
                break
            }
        }
        var value = form.baseWidth * factor
        if form.shoulder != 1 {
            value *= 1 + (form.shoulder - 1) * ForgeMath.smoothstep(0.42, 0.86, t)
        }
        let edge = max(0, 1 - t / 0.05, (t - 0.95) / 0.05)
        value *= 1 - form.bevel * 0.32 * ForgeMath.clamp(edge)
        return max(0.012, value)
    }
}
