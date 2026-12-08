import Foundation

/// Forge is the art-directed asset pipeline: Freebuff sets the direction, Qwen 4
/// builds to it, Flux draws the approved frame, Trellis.2 makes the mesh, and a
/// local capture comes back for review. The type layer is Foundation only so the
/// same code compiles into the app target and the standalone preview shell.
public struct ForgeColor: Codable, Equatable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double

    public init(red: Double, green: Double, blue: Double) {
        self.red = Self.clamp(red)
        self.green = Self.clamp(green)
        self.blue = Self.clamp(blue)
    }

    public init(hex: Int) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    public var hex: Int {
        let r = Int((Self.clamp(red) * 255).rounded())
        let g = Int((Self.clamp(green) * 255).rounded())
        let b = Int((Self.clamp(blue) * 255).rounded())
        return (r << 16) | (g << 8) | b
    }

    public var css: String { String(format: "#%06X", hex) }

    public var luminance: Double {
        0.2126 * red + 0.7152 * green + 0.0722 * blue
    }

    public func mixed(with other: ForgeColor, amount: Double) -> ForgeColor {
        let t = Self.clamp(amount)
        return ForgeColor(
            red: red + (other.red - red) * t,
            green: green + (other.green - green) * t,
            blue: blue + (other.blue - blue) * t
        )
    }

    public func adjusted(brightness: Double, saturation: Double = 1) -> ForgeColor {
        let grey = luminance
        let saturated = ForgeColor(
            red: grey + (red - grey) * saturation,
            green: grey + (green - grey) * saturation,
            blue: grey + (blue - grey) * saturation
        )
        return ForgeColor(
            red: saturated.red * brightness,
            green: saturated.green * brightness,
            blue: saturated.blue * brightness
        )
    }

    /// A perceptual-ish distance: linear RGB, scaled by the maximum channel span.
    /// Used for both palette and material review, so the same threshold means the
    /// same thing in both places.
    public func distance(to other: ForgeColor) -> Double {
        let dr = Self.linear(red) - Self.linear(other.red)
        let dg = Self.linear(green) - Self.linear(other.green)
        let db = Self.linear(blue) - Self.linear(other.blue)
        return min(1, sqrt(dr * dr + dg * dg + db * db) / 1.732)
    }

    private static func linear(_ value: Double) -> Double {
        value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
    }

    private static func clamp(_ value: Double) -> Double {
        value.isFinite ? min(1, max(0, value)) : 0
    }
}

public enum ForgeFinish: String, Codable, CaseIterable, Sendable {
    case rough
    case polished
    case metal
    case glass

    public var title: String {
        switch self {
        case .rough: return "Rough"
        case .polished: return "Polished"
        case .metal: return "Metal"
        case .glass: return "Glass"
        }
    }

    /// Values a material sheet would carry, used by the review to check that the
    /// build kept the finish it was briefed with.
    public var roughness: Double {
        switch self {
        case .rough: return 0.82
        case .polished: return 0.34
        case .metal: return 0.38
        case .glass: return 0.08
        }
    }

    public var metalness: Double {
        switch self {
        case .rough, .polished: return 0
        case .metal: return 0.9
        case .glass: return 0.1
        }
    }
}

public struct ForgeTexture: Codable, Equatable, Sendable {
    public var recipe: String
    public var resolution: Int
    public var tileable: Bool
    public var repeatCount: Double

    public init(recipe: String, resolution: Int, tileable: Bool, repeatCount: Double = 2) {
        self.recipe = recipe
        self.resolution = resolution
        self.tileable = tileable
        self.repeatCount = repeatCount
    }

    public var summary: String {
        "\(resolution)² · \(tileable ? "tileable" : "unique") · \(String(format: "%.1f", repeatCount))×"
    }
}

public enum ForgeMaterialRole: String, Codable, CaseIterable, Sendable {
    case body
    case trim
    case glass
    case plinth

    public var title: String { rawValue.capitalized }
}

public struct ForgeMaterial: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var role: ForgeMaterialRole
    public var color: ForgeColor
    public var finish: ForgeFinish
    public var texture: ForgeTexture

    public init(
        id: String,
        name: String,
        role: ForgeMaterialRole,
        color: ForgeColor,
        finish: ForgeFinish,
        texture: ForgeTexture
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.color = color
        self.finish = finish
        self.texture = texture
    }
}

public enum ForgeProfile: String, Codable, CaseIterable, Sendable {
    case reliquary
    case lantern
    case shard
    case plinth

    public var title: String {
        switch self {
        case .reliquary: return "Faceted reliquary"
        case .lantern: return "Rime lantern"
        case .shard: return "Aurora shard"
        case .plinth: return "Shale plinth"
        }
    }

    public var silhouette: String {
        switch self {
        case .reliquary:
            return "a tapered twelve-sided shaft on a squat base, flat cap, one brass band two thirds up"
        case .lantern:
            return "a lantern column with a recessed glass waist, flared shoulder and a small cap"
        case .shard:
            return "a tall crystal shard, widest below the middle, coming to a six-sided point"
        case .plinth:
            return "a low, wide display block with a chamfered top edge and a recessed foot"
        }
    }
}

/// The geometry brief. Values are metres; the renderer normalises the object to
/// its own bounds, so the same form reads the same at any asset size.
public struct ForgeForm: Codable, Equatable, Sendable {
    public var profile: ForgeProfile
    public var height: Double
    public var baseWidth: Double
    public var shoulder: Double
    public var facets: Int
    public var bevel: Double
    public var trim: Double
    public var plinth: Double
    public var seed: UInt64

    public init(
        profile: ForgeProfile = .reliquary,
        height: Double = 0.9,
        baseWidth: Double = 0.55,
        shoulder: Double = 1,
        facets: Int = 12,
        bevel: Double = 0.1,
        trim: Double = 0.58,
        plinth: Double = 0.14,
        seed: UInt64 = 7
    ) {
        self.profile = profile
        self.height = height
        self.baseWidth = baseWidth
        self.shoulder = shoulder
        self.facets = facets
        self.bevel = bevel
        self.trim = trim
        self.plinth = plinth
        self.seed = seed
    }

    public var clamped: ForgeForm {
        var copy = self
        copy.height = min(1.8, max(0.3, height))
        copy.baseWidth = min(1.2, max(0.2, baseWidth))
        copy.shoulder = min(1.4, max(0.6, shoulder))
        copy.facets = min(24, max(5, facets))
        copy.bevel = min(0.3, max(0, bevel))
        copy.trim = min(0.9, max(0.12, trim))
        copy.plinth = min(0.32, max(0, plinth))
        return copy
    }

    public var summary: String {
        String(
            format: "%@ · %.2f m tall · %.2f m base · %d facets · trim %.0f%%",
            profile.title,
            height,
            baseWidth,
            facets,
            trim * 100
        )
    }
}

/// The exact changes the director asks for. Kept as data, not prose, so a revision
/// actually rebuilds the mesh instead of only changing the review text.
public struct ForgeFormPatch: Codable, Equatable, Sendable {
    public var baseWidth: Double?
    public var height: Double?
    public var facets: Int?
    public var bevel: Double?
    public var trim: Double?
    public var trimColor: ForgeColor?

    public init(
        baseWidth: Double? = nil,
        height: Double? = nil,
        facets: Int? = nil,
        bevel: Double? = nil,
        trim: Double? = nil,
        trimColor: ForgeColor? = nil
    ) {
        self.baseWidth = baseWidth
        self.height = height
        self.facets = facets
        self.bevel = bevel
        self.trim = trim
        self.trimColor = trimColor
    }

    public var isEmpty: Bool {
        baseWidth == nil && height == nil && facets == nil && bevel == nil
            && trim == nil && trimColor == nil
    }

    public var summary: [String] {
        var parts: [String] = []
        if let baseWidth { parts.append(String(format: "base %.2f m", baseWidth)) }
        if let height { parts.append(String(format: "height %.2f m", height)) }
        if let facets { parts.append("\(facets) facets") }
        if let bevel { parts.append(String(format: "bevel %.2f", bevel)) }
        if let trim { parts.append(String(format: "trim at %.0f%%", trim * 100)) }
        if let trimColor { parts.append("trim \(trimColor.css)") }
        return parts
    }

    public func applied(to form: ForgeForm) -> ForgeForm {
        var copy = form
        if let baseWidth { copy.baseWidth = baseWidth }
        if let height { copy.height = height }
        if let facets { copy.facets = facets }
        if let bevel { copy.bevel = bevel }
        if let trim { copy.trim = trim }
        return copy.clamped
    }
}

/// Deterministic seeded noise. Every render of the same plan must agree, otherwise
/// the review would compare two different objects.
public struct ForgeRandom: Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state = state &+ 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    public mutating func unit() -> Double {
        Double(next() >> 11) / Double(UInt64(1) << 53)
    }

    public mutating func signed() -> Double {
        unit() * 2 - 1
    }
}

public struct ForgeVector: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var z: Double

    public init(_ x: Double, _ y: Double, _ z: Double) {
        self.x = x
        self.y = y
        self.z = z
    }

    public static let zero = ForgeVector(0, 0, 0)

    public var length: Double { sqrt(x * x + y * y + z * z) }

    public var normalized: ForgeVector {
        let l = length
        guard l > 0.000_001 else { return .zero }
        return ForgeVector(x / l, y / l, z / l)
    }

    public func dot(_ other: ForgeVector) -> Double {
        x * other.x + y * other.y + z * other.z
    }

    public func cross(_ other: ForgeVector) -> ForgeVector {
        ForgeVector(
            y * other.z - z * other.y,
            z * other.x - x * other.z,
            x * other.y - y * other.x
        )
    }

    public static func - (lhs: ForgeVector, rhs: ForgeVector) -> ForgeVector {
        ForgeVector(lhs.x - rhs.x, lhs.y - rhs.y, lhs.z - rhs.z)
    }

    public static func + (lhs: ForgeVector, rhs: ForgeVector) -> ForgeVector {
        ForgeVector(lhs.x + rhs.x, lhs.y + rhs.y, lhs.z + rhs.z)
    }

    public static func * (lhs: ForgeVector, rhs: Double) -> ForgeVector {
        ForgeVector(lhs.x * rhs, lhs.y * rhs, lhs.z * rhs)
    }
}

public enum ForgeMath {
    public static func clamp(_ value: Double, _ lower: Double = 0, _ upper: Double = 1) -> Double {
        value.isFinite ? min(upper, max(lower, value)) : lower
    }

    public static func smoothstep(_ edge0: Double, _ edge1: Double, _ value: Double) -> Double {
        guard edge1 != edge0 else { return value < edge0 ? 0 : 1 }
        let t = clamp((value - edge0) / (edge1 - edge0))
        return t * t * (3 - 2 * t)
    }

    public static func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double {
        a + (b - a) * clamp(t)
    }
}
