import Foundation

enum WorkspacePage: String, CaseIterable, Identifiable, Hashable {
    case chat
    case agents
    case forge
    case models, qcib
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
    case help
    case debug

    var id: String { rawValue }

    static let navigation: [WorkspacePage] = [
        .chat, .models, .qcib, .engines, .agents, .forge, .image, .video, .threeD, .knowledge, .missions, .browser,
        .connectors, .skills, .performance, .help
    ]

    var title: String {
        switch self {
        case .chat: return "Chat"
        case .agents: return "Agents"
        case .forge: return "Forge"
        case .models: return "Model Shop"
        case .qcib: return "QCIB Benchmark"
        case .image: return "Image"
        case .video: return "Video"
        case .threeD: return "3D"
        case .knowledge: return "Knowledge"
        case .missions: return "Missions"
        case .browser: return "Browser"
        case .connectors: return "Connectors"
        case .skills: return "Skills"
        case .engines: return "Harnesses"
        case .performance: return "Performance"
        case .help: return "Help"
        case .debug: return "Debug"
        }
    }

    var systemImage: String {
        switch self {
        case .chat: return "bubble.left.and.bubble.right"
        case .agents: return "person.3.fill"
        case .forge: return "hammer"
        case .models: return "bag.fill"
        case .qcib: return "checklist.checked"
        case .image: return "photo"
        case .video: return "film"
        case .threeD: return "cube.transparent"
        case .knowledge: return "books.vertical"
        case .missions: return "flag.fill"
        case .browser: return "globe"
        case .connectors: return "puzzlepiece.extension"
        case .skills: return "sparkles"
        case .engines: return "bolt.horizontal"
        case .performance: return "speedometer"
        case .help: return "questionmark.circle"
        case .debug: return "ladybug"
        }
    }
}
