import Foundation

enum WorkspacePage: String, CaseIterable, Identifiable, Hashable {
    case chat
    case models
    case image
    case video
    case threeD
    case knowledge
    case missions
    case browser
    case connectors
    case skills
    case debug

    var id: String { rawValue }

    static let navigation: [WorkspacePage] = [
        .chat, .models, .image, .video, .threeD, .knowledge, .missions, .browser, .connectors, .skills
    ]

    var title: String {
        switch self {
        case .chat: return "Chat"
        case .models: return "Models"
        case .image: return "Image"
        case .video: return "Video"
        case .threeD: return "3D"
        case .knowledge: return "Knowledge"
        case .missions: return "Missions"
        case .browser: return "Browser"
        case .connectors: return "Connectors"
        case .skills: return "Skills"
        case .debug: return "Debug"
        }
    }

    var systemImage: String {
        switch self {
        case .chat: return "bubble.left.and.bubble.right"
        case .models: return "cube.box"
        case .image: return "photo"
        case .video: return "film"
        case .threeD: return "cube.transparent"
        case .knowledge: return "books.vertical"
        case .missions: return "flag.checkered"
        case .browser: return "globe"
        case .connectors: return "puzzlepiece.extension"
        case .skills: return "sparkles"
        case .debug: return "ladybug"
        }
    }

    /// Honest one-liner for pages that are not built yet.
    var arrivalNote: String {
        switch self {
        case .chat:
            return ""
        case .models:
            return "Model discovery, downloads and the quantisation dial arrive in M3."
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
        case .debug:
            return "Hardware, storage and startup diagnostics."
        }
    }
}
