import Foundation

public struct EngineID: RawRepresentable, Codable, Hashable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        self.rawValue = value
    }

    public static let llamaCpp: EngineID = "llamacpp"
    public static let sushi: EngineID = "sushi"

    public var description: String { rawValue }
}

public struct EngineCapabilities: Sendable, Equatable {
    public var formats: [String]
    public var supportsStreaming: Bool
    public var supportsVision: Bool
    public var supportsTools: Bool

    public init(
        formats: [String],
        supportsStreaming: Bool = true,
        supportsVision: Bool = false,
        supportsTools: Bool = false
    ) {
        self.formats = formats
        self.supportsStreaming = supportsStreaming
        self.supportsVision = supportsVision
        self.supportsTools = supportsTools
    }
}

public struct EngineInstallation: Sendable, Equatable {
    public var binaryURL: URL
    public var version: String?

    public init(binaryURL: URL, version: String? = nil) {
        self.binaryURL = binaryURL
        self.version = version
    }
}

public enum EngineInstallState: Sendable, Equatable {
    case unknown
    case checking
    case found(EngineInstallation)
    case notFound
    case unsupported(String)

    public var isFound: Bool {
        if case .found = self { return true }
        return false
    }

    public var summary: String {
        switch self {
        case .unknown: return "Not checked"
        case .checking: return "Checking…"
        case .found(let installation):
            return installation.version.map { "Installed · \($0)" } ?? "Installed"
        case .notFound: return "Not installed"
        case .unsupported(let reason): return "Unsupported — \(reason)"
        }
    }
}

public struct EngineRequirements: Sendable, Equatable {
    public var minimumMacOSMajor: Int?
    public var requiresAppleSilicon: Bool
    public var notes: String?

    public init(minimumMacOSMajor: Int? = nil, requiresAppleSilicon: Bool = false, notes: String? = nil) {
        self.minimumMacOSMajor = minimumMacOSMajor
        self.requiresAppleSilicon = requiresAppleSilicon
        self.notes = notes
    }
}

public struct EngineConfig: Sendable, Equatable {
    public var contextSize: Int
    public var gpuLayers: Int
    public var extraArguments: [String]
    public var apiKey: String?
    public var offline: Bool

    public init(
        contextSize: Int,
        gpuLayers: Int = 99,
        extraArguments: [String] = [],
        apiKey: String? = nil,
        offline: Bool = false
    ) {
        self.contextSize = max(512, contextSize)
        self.gpuLayers = gpuLayers
        self.extraArguments = extraArguments
        self.apiKey = apiKey
        self.offline = offline
    }
}

public struct EngineSession: Sendable, Equatable {
    public var engineID: EngineID
    public var baseURL: URL
    public var apiKey: String?
    public var modelID: String
    public var processID: Int32
    public var logURL: URL
    public var startedAt: Date

    public init(
        engineID: EngineID,
        baseURL: URL,
        apiKey: String?,
        modelID: String,
        processID: Int32,
        logURL: URL,
        startedAt: Date = Date()
    ) {
        self.engineID = engineID
        self.baseURL = baseURL
        self.apiKey = apiKey
        self.modelID = modelID
        self.processID = processID
        self.logURL = logURL
        self.startedAt = startedAt
    }
}

public enum EngineError: LocalizedError, Sendable, Equatable {
    case notInstalled
    case unsupported(String)
    case binaryNotExecutable(URL)
    case portUnavailable
    case modelMissing(URL)
    case launchFailed(String)
    case healthCheckFailed(String)
    case httpStatus(Int, String)

    public var errorDescription: String? {
        switch self {
        case .notInstalled:
            return "llama-server was not found. Choose the binary in Engines or install llama.cpp."
        case .unsupported(let reason):
            return reason
        case .binaryNotExecutable(let url):
            return "\(url.lastPathComponent) is not executable."
        case .portUnavailable:
            return "No loopback port could be reserved."
        case .modelMissing(let url):
            return "The model file is missing: \(url.path)"
        case .launchFailed(let detail):
            return "The engine did not launch: \(detail)"
        case .healthCheckFailed(let detail):
            return "The engine did not become healthy: \(detail)"
        case .httpStatus(let code, let body):
            return "The engine returned HTTP \(code): \(body)"
        }
    }
}

/// Every engine adapter is an actor so process state cannot race a view. A conforming
/// type starts or stops one trusted runtime; it never implements inference itself.
public protocol EngineAdapter: Actor {
    var id: EngineID { get }
    var displayName: String { get }
    var capabilities: EngineCapabilities { get }
    var requirements: EngineRequirements { get }

    func detect() async -> EngineInstallState
    func start(model: LocalModel, config: EngineConfig) async throws -> EngineSession
    func stop() async
    func logTail(maxLines: Int) async -> [String]
}
