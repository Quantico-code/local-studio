import Foundation

/// The two Xenon tiers named by the project. The Hugging Face repositories do
/// not ship weights; each one is a recipe over Qwen3-VL, an image model and
/// TRELLIS.2. Everything here is metadata, not a downloaded model.
struct XenonTier: Identifiable, Hashable {
    let id: String
    let name: String
    let repo: String
    let promptModel: String
    let imageModel: String
    let meshModel: String
    let note: String

    var repoURL: URL {
        URL(string: "https://huggingface.co/\(repo)")!
    }
}

enum XenonPhase: String {
    case idle
    case installing
    case running
    case succeeded
    case failed

    var title: String {
        switch self {
        case .idle: return "Not run"
        case .installing: return "Installing"
        case .running: return "Running"
        case .succeeded: return "Complete"
        case .failed: return "Failed"
        }
    }
}

/// A completed bridge run. Token speed is only present when the bridge could see
/// the Qwen generate call; image and mesh stage times always come from wrappers
/// around the official pipeline methods.
struct XenonMetrics: Equatable {
    let prompt: String
    let tokens: Int?
    let tokenSeconds: Double?
    let imageSeconds: Double?
    let meshSeconds: Double?
    let totalSeconds: Double
    let imagePath: String?
    let glbPath: String?
    let imageBytes: Int
    let glbBytes: Int

    var tokensPerSecond: Double? {
        guard let tokens, let tokenSeconds, tokenSeconds > 0, tokens > 0 else { return nil }
        return Double(tokens) / tokenSeconds
    }

    var imageSummary: String {
        guard let imageSeconds else { return "—" }
        return String(format: "%.1fs", imageSeconds)
    }

    var meshSummary: String {
        guard let meshSeconds else { return "—" }
        return String(format: "%.1fs", meshSeconds)
    }
}

struct XenonBridgePayload: Decodable {
    let ok: Bool
    let error: String?
    let prompt: String?
    let tokens: Int?
    let tokenSeconds: Double?
    let imageSeconds: Double?
    let meshSeconds: Double?
    let totalSeconds: Double?
    let imagePath: String?
    let glbPath: String?
    let imageBytes: Int?
    let glbBytes: Int?

    enum CodingKeys: String, CodingKey {
        case ok
        case error
        case prompt
        case tokens
        case tokenSeconds = "token_seconds"
        case imageSeconds = "image_seconds"
        case meshSeconds = "mesh_seconds"
        case totalSeconds = "total_seconds"
        case imagePath = "image_path"
        case glbPath = "glb_path"
        case imageBytes = "image_bytes"
        case glbBytes = "glb_bytes"
    }
}

enum XenonPaths {
    static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Local Studio/Xenon", isDirectory: true)
    }

    static func tierDirectory(_ id: String) -> URL {
        root.appendingPathComponent(id, isDirectory: true)
    }

    static func bridge() -> URL? {
        Bundle.main.url(forResource: "xenon_bridge", withExtension: "py", subdirectory: "Xenon")
    }

    static func setup() -> URL? {
        Bundle.main.url(forResource: "setup_xenon", withExtension: "sh", subdirectory: "Xenon")
    }
}
