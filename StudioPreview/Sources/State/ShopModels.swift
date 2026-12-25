import Foundation

/// The three local inference engines the shop installs into.
enum ShopEngine: String, CaseIterable, Identifiable, Codable {
    case mlx = "MLX"
    case ollama = "Ollama"
    case llama = "llama.cpp"

    var id: String { rawValue }
    var harnessID: String {
        switch self {
        case .mlx: return "mlx"
        case .ollama: return "ollama"
        case .llama: return "llamacpp"
        }
    }
    var symbol: String {
        switch self {
        case .mlx: return "sparkles"
        case .ollama: return "shippingbox.fill"
        case .llama: return "cpu"
        }
    }
    var accentHex: UInt32 {
        switch self {
        case .mlx: return 0x25C2F4
        case .ollama: return 0x1FE8C6
        case .llama: return 0x2F6FF6
        }
    }
    var summary: String {
        switch self {
        case .mlx: return "Apple's framework for Apple Silicon. Runs full checkpoints and safetensors snapshots through mlx_lm.server."
        case .ollama: return "One command per model. Quanti AI pulls the tag into Ollama and selects it for chat."
        case .llama: return "GGUF files downloaded straight from Hugging Face. Served by llama-server, or added to Ollama when only Ollama is installed."
        }
    }
}

/// Store shelves. Every product belongs to one shelf so nothing appears twice.
enum ShopShelf: String, CaseIterable, Identifiable {
    case quanti = "Quanti AI"
    case coding = "Coding & agents"
    case light = "Small & fast"
    case vision = "Vision, audio & images"
    case reasoning = "Reasoning"
    case general = "General purpose"

    var id: String { rawValue }
    var title: String { rawValue }
    var subtitle: String {
        switch self {
        case .quanti: return "Rune, Paragraph and Xenon, published by Quanti AI on Hugging Face."
        case .coding: return "Purpose-built for code, tools and long-horizon agent work."
        case .light: return "Drafting, classification and laptop-sized assistants."
        case .vision: return "Image, audio, speech and video understanding."
        case .reasoning: return "Models that think before they answer."
        case .general: return "Strong all-round open weights for everyday chat."
        }
    }
}

struct ShopProduct: Identifiable, Equatable {
    let id: String
    let name: String
    let org: String
    let repo: String
    let tagline: String
    let kind: String
    let params: String
    let context: String
    let license: String
    let badges: [String]
    let ollamaTag: String?
    let gated: Bool
    let shelf: ShopShelf
    let hero: Bool

    var url: URL { URL(string: "https://huggingface.co/\(repo)")! }
    var slug: String {
        repo.split(separator: "/").joined(separator: "-")
            .lowercased()
            .filter { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" }
    }
}

struct ShopFile: Equatable, Codable, Identifiable {
    let path: String
    let bytes: Int64

    var id: String { path }
    var name: String { path.split(separator: "/").last.map(String.init) ?? path }
}

/// One downloadable choice inside a product: a GGUF quant, an MLX snapshot,
/// or an Ollama tag pull.
struct ShopVariant: Equatable, Identifiable {
    let label: String
    let engine: ShopEngine
    let files: [ShopFile]
    let ollamaTag: String?
    let recommended: Bool
    let note: String?

    var id: String { engine.rawValue + "::" + label }
    var bytes: Int64 { files.reduce(0) { $0 + max(0, $1.bytes) } }
    var isOllama: Bool { ollamaTag != nil }

    var detail: String {
        if let ollamaTag { return "ollama pull \(ollamaTag)" }
        let size = MachineInfo.bytes(UInt64(max(0, bytes)))
        if files.count == 1 { return "\(size) · 1 file" }
        return "\(size) · \(files.count) files"
    }
}

struct InstalledModel: Codable, Identifiable, Equatable {
    let id: String
    let name: String
    let repo: String
    let engine: ShopEngine
    let variantLabel: String
    let path: String
    let bytes: Int64
    let ollamaTag: String?
    let installedAt: Date
    /// True when this app installed it (so removing it may delete the files).
    let owned: Bool

    /// Filesystem- and Ollama-safe slug, e.g. `quantilimited-rune-2` or `qwen3-0.6b`.
    var slug: String {
        let base = repo.isEmpty ? (ollamaTag ?? name) : repo
        return base.lowercased()
            .map { $0.isLetter || $0.isNumber ? $0 : "-" }
            .reduce(into: "") { result, character in
                if character == "-" && result.last == "-" { return }
                result.append(character)
            }
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
    }

    var availabilityIssue: String? {
        guard engine == .llama, !path.isEmpty else { return nil }
        if HuggingFaceCodec.isAccessoryGGUF(path) {
            return "This is an MTP draft head, not the model weights. Download a complete GGUF quant before using it."
        }
        return nil
    }
}

enum ShopTransferState: Equatable {
    case queued
    case running
    case installing
    case done
    case failed
    case cancelled

    var isActive: Bool {
        switch self {
        case .queued, .running, .installing: return true
        case .done, .failed, .cancelled: return false
        }
    }
}

struct ShopDownload: Identifiable, Equatable {
    let id: UUID
    let productID: String
    let name: String
    let repo: String
    let engine: ShopEngine
    let variant: ShopVariant
    var state: ShopTransferState
    var received: Int64
    var total: Int64
    var fraction: Double?
    var speed: Double
    var status: String
    var message: String?
    let startedAt: Date
}

struct ShopNotice: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let detail: String
    let isError: Bool

    static func error(_ title: String, _ detail: String) -> ShopNotice {
        ShopNotice(title: title, detail: detail, isError: true)
    }

    static func info(_ title: String, _ detail: String) -> ShopNotice {
        ShopNotice(title: title, detail: detail, isError: false)
    }
}

struct HFSearchResult: Identifiable, Equatable {
    let id: String
    let downloads: Int
    let likes: Int
    let pipelineTag: String?
    let license: String?
    let gated: Bool
    let tags: [String]

    var org: String { id.split(separator: "/").first.map(String.init) ?? "huggingface" }
    var name: String { id.split(separator: "/").last.map(String.init) ?? id }

    var product: ShopProduct {
        let kind = pipelineTag?.replacingOccurrences(of: "-", with: " ").capitalized ?? "Model"
        return ShopProduct(
            id: "hf-\(id.lowercased())",
            name: name,
            org: org,
            repo: id,
            tagline: "Hugging Face repository · \(kind)\(license.map { " · \($0)" } ?? "")",
            kind: kind,
            params: "—",
            context: "—",
            license: license ?? "See model card",
            badges: gated ? ["Gated"] : ["Hugging Face"],
            ollamaTag: nil,
            gated: gated,
            shelf: .general,
            hero: false
        )
    }
}

struct HFModelDetail: Equatable {
    let files: [ShopFile]
    let gated: Bool
    let license: String?
    let pipelineTag: String?
    let downloads: Int
    let likes: Int
}

/// Where downloaded weights live, and the path rules that keep repo names from
/// escaping that folder.
enum ShopPaths {
    static let appFolderName = "Quanti AI"
    static let serversFolderName = "Servers"

    static var supportRoot: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base.appendingPathComponent(appFolderName, isDirectory: true)
    }

    static var modelsRoot: URL { supportRoot.appendingPathComponent("Models", isDirectory: true) }

    /// `org/repo` becomes `org__repo`. Every other character is replaced, so a
    /// crafted repo name can only ever name one folder inside the root.
    static func folderName(for repo: String) -> String {
        let cleaned = repo.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "/", with: "__")
            .map { character -> Character in
                if character.isLetter || character.isNumber || character == "-" || character == "_" || character == "." {
                    return character
                }
                return "_"
            }
        let name = String(cleaned)
        if name.isEmpty || name == "." || name == ".." { return "model" }
        return name
    }

    static func folder(for repo: String, root: URL) -> URL {
        root.appendingPathComponent(folderName(for: repo), isDirectory: true)
    }

    static func isValidRepo(_ repo: String) -> Bool {
        let parts = repo.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }
        return parts.allSatisfy { part in
            !part.isEmpty && part != "." && part != ".."
                && part.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_" || $0 == "." }
        }
    }

    static func isSafeRelativePath(_ path: String) -> Bool {
        guard !path.isEmpty, !path.hasPrefix("/") else { return false }
        let parts = path.split(separator: "/", omittingEmptySubsequences: false)
        return parts.allSatisfy { part in
            !part.isEmpty && part != "." && part != ".." && !part.contains("\\")
        }
    }

    /// Destination for one downloaded file, or nil when the path tries to leave
    /// the repo folder.
    static func fileURL(root: URL, repo: String, file: String) -> URL? {
        guard isValidRepo(repo), isSafeRelativePath(file) else { return nil }
        return folder(for: repo, root: root).appendingPathComponent(file)
    }

    static func availableBytes(at url: URL) -> Int64 {
        var probe = url
        while !FileManager.default.fileExists(atPath: probe.path) {
            let parent = probe.deletingLastPathComponent()
            if parent.path == probe.path { break }
            probe = parent
        }
        let values = try? probe.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return Int64(values?.volumeAvailableCapacityForImportantUsage ?? 0)
    }

    /// True when the volume can hold every file plus a small working margin.
    static func fits(required: Int64, available: Int64) -> Bool {
        guard required > 0 else { return true }
        return available >= required + 64 * 1_024 * 1_024
    }
}
