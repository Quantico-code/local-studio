import Foundation

struct GalleryImage: Identifiable {
    let id: UUID
    let prompt: String
    let seed: Int
    let steps: Int
    let aspect: String
    let style: String
    /// The negative prompt recorded with this result. The sample engine does
    /// not change pixels from it, but the setting travels with the sample.
    let negative: String
    /// Base name of a bundled sample image in Resources/Samples.
    let asset: String
    let createdAt: Date
}

struct VideoFrame: Identifiable {
    let id: UUID
    let asset: String
    let caption: String
    let seconds: Double
}

struct VideoProject: Identifiable {
    let id: UUID
    var title: String
    var prompt: String
    var duration: Double
    var fps: Int
    var frames: [VideoFrame]
}

struct KnowledgeChunk: Identifiable {
    let id: UUID
    let heading: String
    let page: Int
    let text: String
}

struct KnowledgeDocument: Identifiable {
    let id: UUID
    var name: String
    var kind: String
    var pages: Int
    var bytes: Int
    var chunks: [KnowledgeChunk]
    var indexed: Bool
    var progress: Double
}

enum MissionStepStatus: String {
    case queued
    case running
    case done
    case blocking

    var title: String {
        switch self {
        case .queued: return "Queued"
        case .running: return "Running"
        case .done: return "Done"
        case .blocking: return "Needs approval"
        }
    }
}

struct MissionStep: Identifiable {
    let id: UUID
    let title: String
    let detail: String
    var status: MissionStepStatus
    var requiresApproval: Bool
}

enum MissionState: String {
    case ready
    case running
    case paused
    case waiting
    case complete

    var title: String {
        switch self {
        case .ready: return "Ready"
        case .running: return "Running"
        case .paused: return "Paused"
        case .waiting: return "Waiting for you"
        case .complete: return "Complete"
        }
    }
}

struct Mission: Identifiable {
    let id: UUID
    var title: String
    var goal: String
    var steps: [MissionStep]
    var tokens: Int
    var started: Date?
    var state: MissionState
}

enum ToolRisk: String {
    case read
    case write
    case execute

    var title: String { rawValue.capitalized }
}

struct ConnectorTool: Identifiable {
    let id: UUID
    let name: String
    let risk: ToolRisk
    var allowed: Bool
}

struct Connector: Identifiable {
    let id: UUID
    let name: String
    let symbol: String
    let summary: String
    var connected: Bool
    var tools: [ConnectorTool]
}

struct Skill: Identifiable {
    let id: UUID
    var name: String
    var trigger: String
    var instructions: String
    var symbol: String
    var enabled: Bool
    var uses: Int
}

enum FeaturedSamples {
    static let assets = [
        "image-ridge",
        "image-spirit",
        "image-texture",
        "image-neon"
    ]
}
