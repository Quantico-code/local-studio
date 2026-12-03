import Foundation

/// The bundled model catalog. Entries are data, never code: a model is added only
/// after its repository, sizes, licence and capabilities have been checked against
/// the publisher. The catalog is intentionally allowed to be empty.
public struct ModelCatalog: Codable, Sendable, Equatable {
    public static let currentSchemaVersion = 1

    public var schemaVersion: Int
    public var updatedAt: String
    public var notes: String?
    public var models: [CatalogModel]

    public init(
        schemaVersion: Int = ModelCatalog.currentSchemaVersion,
        updatedAt: String,
        notes: String? = nil,
        models: [CatalogModel] = []
    ) {
        self.schemaVersion = schemaVersion
        self.updatedAt = updatedAt
        self.notes = notes
        self.models = models
    }

    public static let empty = ModelCatalog(updatedAt: "1970-01-01", models: [])

    public func model(id: String) -> CatalogModel? {
        models.first { $0.id == id }
    }

    public static func load(from url: URL) throws -> ModelCatalog {
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(ModelCatalog.self, from: data)
    }

    /// Loads the catalog shipped in the app bundle. A missing resource is an empty
    /// catalog, not a crash: a development build without resources still starts.
    public static func loadBundled(bundle: Bundle = .main) throws -> ModelCatalog {
        guard let url = bundle.url(forResource: "catalog", withExtension: "json") else {
            return .empty
        }
        return try load(from: url)
    }

    /// Structural validation. This catches catalog mistakes before a view has to
    /// interpret them; factual verification remains a review responsibility.
    public func validate() throws {
        guard schemaVersion == Self.currentSchemaVersion else {
            throw CatalogValidationError.unsupportedSchema(schemaVersion)
        }

        var seen = Set<String>()
        for model in models {
            guard seen.insert(model.id).inserted else {
                throw CatalogValidationError.duplicateModelID(model.id)
            }
            guard !model.name.isEmpty else {
                throw CatalogValidationError.missingName(model.id)
            }
            guard !model.variants.isEmpty else {
                throw CatalogValidationError.noVariants(model.id)
            }

            var variantIDs = Set<String>()
            for variant in model.variants {
                guard variantIDs.insert(variant.id).inserted else {
                    throw CatalogValidationError.duplicateVariantID("\(model.id)/\(variant.id)")
                }
                guard variant.bytes > 0 else {
                    throw CatalogValidationError.invalidBytes("\(model.id)/\(variant.id)")
                }
                guard variant.url.hasPrefix("https://") else {
                    throw CatalogValidationError.invalidSource("\(model.id)/\(variant.id)")
                }
            }

            if let defaultVariantID = model.defaultVariantID {
                guard variantIDs.contains(defaultVariantID) else {
                    throw CatalogValidationError.unknownDefaultVariant("\(model.id)/\(defaultVariantID)")
                }
            }
        }
    }

    /// The model a new chat should offer when nothing has been chosen yet. Returns nil
    /// when every variant is marked experimental or no model has a default.
    public var preferredModel: CatalogModel? {
        models.first { model in
            model.defaultVariantID != nil && model.variants.contains { !$0.experimental }
        }
    }
}

public struct CatalogModel: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var family: String
    public var publisher: String
    public var released: String
    public var summary: String
    public var categories: [String]
    public var capabilities: ModelCapabilities
    public var architecture: ModelArchitecture
    public var quality: ModelQuality?
    public var license: ModelLicense
    public var variants: [ModelVariant]
    public var defaultVariantID: String?
    public var sources: [ModelSource]

    public init(
        id: String,
        name: String,
        family: String,
        publisher: String,
        released: String,
        summary: String,
        categories: [String],
        capabilities: ModelCapabilities,
        architecture: ModelArchitecture,
        quality: ModelQuality? = nil,
        license: ModelLicense,
        variants: [ModelVariant],
        defaultVariantID: String? = nil,
        sources: [ModelSource] = []
    ) {
        self.id = id
        self.name = name
        self.family = family
        self.publisher = publisher
        self.released = released
        self.summary = summary
        self.categories = categories
        self.capabilities = capabilities
        self.architecture = architecture
        self.quality = quality
        self.license = license
        self.variants = variants
        self.defaultVariantID = defaultVariantID
        self.sources = sources
    }

    public var defaultVariant: ModelVariant? {
        if let defaultVariantID, let variant = variants.first(where: { $0.id == defaultVariantID }) {
            return variant
        }
        return variants.first
    }
}

public struct ModelCapabilities: Codable, Sendable, Equatable {
    public var vision: Bool
    public var video: Bool
    public var tools: Bool
    public var thinkingLevels: [String]
    public var contextMax: Int

    public init(
        vision: Bool = false,
        video: Bool = false,
        tools: Bool = false,
        thinkingLevels: [String] = [],
        contextMax: Int
    ) {
        self.vision = vision
        self.video = video
        self.tools = tools
        self.thinkingLevels = thinkingLevels
        self.contextMax = contextMax
    }
}

public struct ModelArchitecture: Codable, Sendable, Equatable {
    public var kind: String
    public var totalParameters: Double
    public var activeParameters: Double?
    public var layers: Int?
    public var kvHeads: Int?
    public var headDim: Int?
    public var experts: Int?
    public var activeExperts: Int?
    public var ngramParameters: Double?
    public var mtpParameters: Double?

    public init(
        kind: String,
        totalParameters: Double,
        activeParameters: Double? = nil,
        layers: Int? = nil,
        kvHeads: Int? = nil,
        headDim: Int? = nil,
        experts: Int? = nil,
        activeExperts: Int? = nil,
        ngramParameters: Double? = nil,
        mtpParameters: Double? = nil
    ) {
        self.kind = kind
        self.totalParameters = totalParameters
        self.activeParameters = activeParameters
        self.layers = layers
        self.kvHeads = kvHeads
        self.headDim = headDim
        self.experts = experts
        self.activeExperts = activeExperts
        self.ngramParameters = ngramParameters
        self.mtpParameters = mtpParameters
    }

    public var parameterSummary: String {
        var parts: [String] = []
        if totalParameters > 0 {
            let total = ModelArchitecture.number(totalParameters)
            parts.append("\(total)B total")
        }
        if let activeParameters {
            parts.append("\(ModelArchitecture.number(activeParameters))B active")
        }
        return parts.joined(separator: " · ")
    }

    private static func number(_ value: Double) -> String {
        if value.rounded() == value {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }
}

public struct ModelQuality: Codable, Sendable, Equatable {
    /// A sourced label such as "Measured". No A–F tier is assigned without a
    /// comparable, published evaluation.
    public var tier: String?
    public var kld: Double?
    public var top1Agreement: Double?
    public var note: String?
    public var sources: [String]

    public init(
        tier: String? = nil,
        kld: Double? = nil,
        top1Agreement: Double? = nil,
        note: String? = nil,
        sources: [String] = []
    ) {
        self.tier = tier
        self.kld = kld
        self.top1Agreement = top1Agreement
        self.note = note
        self.sources = sources
    }

    public var summary: String? {
        if let kld, let top1Agreement {
            return String(format: "KLD %.4f · top-1 %.2f%%", kld, top1Agreement * 100)
        }
        if let top1Agreement {
            return String(format: "top-1 %.2f%%", top1Agreement * 100)
        }
        return note
    }
}

public struct ModelLicense: Codable, Sendable, Equatable {
    public var name: String
    public var commercialUse: Bool
    public var conditions: String?

    public init(name: String, commercialUse: Bool, conditions: String? = nil) {
        self.name = name
        self.commercialUse = commercialUse
        self.conditions = conditions
    }
}

public struct ModelVariant: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    /// "gguf", "mlx", "stq", "exl3", …
    public var format: String
    public var quant: String
    public var bitsPerWeight: Double
    /// Whole download, including an n-gram table that may stay on disk.
    public var bytes: UInt64
    /// What must be resident in GPU/unified memory at `measuredAtContext`.
    /// Nil means the whole file is expected to be resident.
    public var residentBytes: UInt64?
    /// Bytes read from SSD while serving; nil means no streaming data.
    public var ssdBytes: UInt64?
    public var contextWindow: Int?
    /// Context at which `residentBytes` was measured. 0 means weights only.
    public var measuredAtContext: Int?
    /// Additional memory per context token beyond `measuredAtContext`.
    public var kvBytesPerToken: UInt64?
    public var engines: [String]
    public var minEngineVersions: [String: String]
    public var source: ModelSource
    public var minimumMacOS: String?
    public var experimental: Bool
    public var notes: String?

    public init(
        id: String,
        format: String,
        quant: String,
        bitsPerWeight: Double,
        bytes: UInt64,
        residentBytes: UInt64? = nil,
        ssdBytes: UInt64? = nil,
        contextWindow: Int? = nil,
        measuredAtContext: Int? = nil,
        kvBytesPerToken: UInt64? = nil,
        engines: [String],
        minEngineVersions: [String: String] = [:],
        source: ModelSource,
        minimumMacOS: String? = nil,
        experimental: Bool = false,
        notes: String? = nil
    ) {
        self.id = id
        self.format = format
        self.quant = quant
        self.bitsPerWeight = bitsPerWeight
        self.bytes = bytes
        self.residentBytes = residentBytes
        self.ssdBytes = ssdBytes
        self.contextWindow = contextWindow
        self.measuredAtContext = measuredAtContext
        self.kvBytesPerToken = kvBytesPerToken
        self.engines = engines
        self.minEngineVersions = minEngineVersions
        self.source = source
        self.minimumMacOS = minimumMacOS
        self.experimental = experimental
        self.notes = notes
    }

    public var url: String { source.url }

    public var displaySize: String { ByteFormatting.string(bytes: bytes) }

    public var residentDisplaySize: String {
        guard let residentBytes else { return "—" }
        return ByteFormatting.string(bytes: residentBytes)
    }

    public var ssdDisplaySize: String? {
        guard let ssdBytes, ssdBytes > 0 else { return nil }
        return ByteFormatting.string(bytes: ssdBytes)
    }

    public var engineSummary: String {
        engines.isEmpty ? "No engine recorded" : engines.joined(separator: " · ")
    }
}

public struct ModelSource: Codable, Sendable, Equatable {
    public var label: String
    public var url: String

    public init(label: String, url: String) {
        self.label = label
        self.url = url
    }
}

public enum CatalogValidationError: Error, Equatable, Sendable {
    case unsupportedSchema(Int)
    case duplicateModelID(String)
    case missingName(String)
    case noVariants(String)
    case duplicateVariantID(String)
    case invalidBytes(String)
    case invalidSource(String)
    case unknownDefaultVariant(String)
}
