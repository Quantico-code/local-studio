import Foundation

enum WorkspacePage: String, CaseIterable, Identifiable, Hashable {
    case chat
    case agents
    case forge
    case models
    case image
    case video
    case threeD
    case knowledge
    case missions
    case browser
    case connectors
    case skills
    case engines
    case performance
    case debug

    var id: String { rawValue }

    static let navigation: [WorkspacePage] = [
        .chat, .agents, .forge, .models, .image, .video, .threeD, .knowledge, .missions, .browser, .connectors, .skills,
        .engines, .performance
    ]

    var title: String {
        switch self {
        case .chat: return "Chat"
        case .agents: return "Agents"
        case .forge: return "Forge"
        case .models: return "Model Shop"
        case .image: return "Image"
        case .video: return "Video"
        case .threeD: return "3D"
        case .knowledge: return "Knowledge"
        case .missions: return "Missions"
        case .browser: return "Browser"
        case .connectors: return "Connectors"
        case .skills: return "Skills"
        case .engines: return "Engines"
        case .performance: return "Performance"
        case .debug: return "Debug"
        }
    }

    var systemImage: String {
        switch self {
        case .chat: return "bubble.left.and.bubble.right"
        case .agents: return "person.3.fill"
        case .forge: return "hammer"
        case .models: return "bag.fill"
        case .image: return "photo"
        case .video: return "film"
        case .threeD: return "cube.transparent"
        case .knowledge: return "books.vertical"
        case .missions: return "flag.checkered"
        case .browser: return "globe"
        case .connectors: return "puzzlepiece.extension"
        case .skills: return "sparkles"
        case .engines: return "power"
        case .performance: return "speedometer"
        case .debug: return "ladybug"
        }
    }

    /// Honest one-liner for pages that are not built yet.
    var arrivalNote: String {
        switch self {
        case .chat:
            return ""
        case .agents:
            return "Multi-agent studio: editable roles, a dependency-aware scheduler, concurrent jobs and a live handoff topology."
        case .forge:
            return "Art-directed asset runs: Freebuff briefs an asset, the Qwen 4, Flux and Trellis.2 handoffs stand in locally, and the captures come back for a measured review before the next asset."
        case .models:
            return "Verified catalog entries, fit planning and imported GGUF files. Discovery, downloads and the quantisation dial are later additions."
        case .image:
            return "Image generation and editing arrive in M8."
        case .video:
            return "Video generation arrives in M8."
        case .threeD:
            return "3D generation and the live Blender link arrive in M9."
        case .knowledge:
            return "Local retrieval with page citations arrives in M11."
        case .missions:
            return "Long-running missions and their live view arrive in M10."
        case .browser:
            return "The agent browser and its session log arrive in M10."
        case .connectors:
            return "MCP connectors and their per-tool permissions arrive in M7 and M11."
        case .skills:
            return "Skills and their editor arrive in M7."
        case .engines:
            return "Detect and supervise the local text engine. Detection is real; installation is manual until the signed installer lands."
        case .performance:
            return "Measured hardware, app memory and model-fit numbers. Live engine benchmarks arrive in M5."
        case .debug:
            return "Hardware, storage and startup diagnostics."
        }
    }
}
