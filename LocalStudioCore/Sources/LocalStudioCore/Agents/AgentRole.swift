import Foundation

public enum AgentRoleKind: String, Codable, CaseIterable, Sendable, Identifiable {
    case orchestrator
    case artDirector
    case researcher
    case conceptArtist
    case modeler3D
    case technicalArtist
    case engineer
    case critic
    case custom

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .orchestrator: return "Orchestrator"
        case .artDirector: return "Art director"
        case .researcher: return "Reference researcher"
        case .conceptArtist: return "Concept artist"
        case .modeler3D: return "3D modeller"
        case .technicalArtist: return "Technical artist"
        case .engineer: return "Engineer"
        case .critic: return "Critic"
        case .custom: return "Custom role"
        }
    }

    public var symbol: String {
        switch self {
        case .orchestrator: return "crown"
        case .artDirector: return "paintpalette"
        case .researcher: return "books.vertical"
        case .conceptArtist: return "photo.artframe"
        case .modeler3D: return "cube.transparent"
        case .technicalArtist: return "wand.and.stars"
        case .engineer: return "chevron.left.forwardslash.chevron.right"
        case .critic: return "eye"
        case .custom: return "person"
        }
    }

    public var defaultMission: String {
        switch self {
        case .orchestrator:
            return "Turn the team goal into a dependency-aware plan, assign the right specialist to each job, and keep the team unblocked. Do not do specialist work yourself unless it is a small integration task."
        case .artDirector:
            return "Protect a coherent visual direction. Translate the game brief into an art bible, review concept and 3D outputs against it, and resolve visual conflicts."
        case .researcher:
            return "Collect concrete references and constraints. Summarise what the team should imitate, what it must avoid, and which references support each decision."
        case .conceptArtist:
            return "Turn an art direction into precise image-generation briefs and, where a runtime is available, images. State the camera, silhouette, palette, materials and negative constraints."
        case .modeler3D:
            return "Turn concept art into production-ready 3D briefs: scale, topology, materials, pivots, collision, LODs and export requirements. Use a 3D runtime when one is installed."
        case .technicalArtist:
            return "Bridge art and engineering. Define import settings, shaders, rigs, naming, performance budgets and the handoff contract between assets and code."
        case .engineer:
            return "Build the playable slice. Produce complete, runnable code and data files, keep dependencies explicit, and never claim a build or test ran unless it did."
        case .critic:
            return "Review the work against the brief. Report blocking defects first, then polish. Every finding needs a repro or a concrete acceptance check."
        case .custom:
            return "Do the job described by the team lead. Be concrete about inputs, deliverables and unresolved risks."
        }
    }

    public var defaultTools: [AgentTool] {
        switch self {
        case .orchestrator:
            return [.readFiles, .review]
        case .artDirector:
            return [.readFiles, .inspectImage, .review]
        case .researcher:
            return [.webSearch, .readFiles, .writeFiles, .inspectImage]
        case .conceptArtist:
            return [.generateImage, .readFiles, .writeFiles]
        case .modeler3D:
            return [.generate3D, .blenderScene, .readFiles, .writeFiles]
        case .technicalArtist:
            return [.inspectImage, .blenderScene, .readFiles, .writeFiles]
        case .engineer:
            return [.readFiles, .writeFiles, .listFiles]
        case .critic:
            return [.readFiles, .inspectImage, .review]
        case .custom:
            return [.readFiles, .writeFiles]
        }
    }

    public var defaultColor: AgentRoleColor {
        switch self {
        case .orchestrator: return .amber
        case .artDirector: return .magenta
        case .researcher: return .blue
        case .conceptArtist: return .violet
        case .modeler3D: return .cyan
        case .technicalArtist: return .green
        case .engineer: return .mint
        case .critic: return .slate
        case .custom: return .slate
        }
    }
}

public enum AgentRoleColor: String, Codable, CaseIterable, Sendable {
    case mint
    case cyan
    case violet
    case magenta
    case amber
    case blue
    case green
    case slate
}

public enum AgentTool: String, Codable, CaseIterable, Sendable, Identifiable {
    case readFiles
    case writeFiles
    case listFiles
    case generateImage
    case inspectImage
    case generate3D
    case blenderScene
    case webSearch
    case review
    case shell

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .readFiles: return "Read files"
        case .writeFiles: return "Write files"
        case .listFiles: return "List files"
        case .generateImage: return "Generate images"
        case .inspectImage: return "Inspect images"
        case .generate3D: return "Generate 3D"
        case .blenderScene: return "Blender scene"
        case .webSearch: return "Web search"
        case .review: return "Review"
        case .shell: return "Shell"
        }
    }

    public var symbol: String {
        switch self {
        case .readFiles: return "doc.text"
        case .writeFiles: return "square.and.pencil"
        case .listFiles: return "folder"
        case .generateImage: return "photo.badge.plus"
        case .inspectImage: return "eye"
        case .generate3D: return "cube.transparent"
        case .blenderScene: return "square.stack.3d.up"
        case .webSearch: return "globe"
        case .review: return "checkmark.seal"
        case .shell: return "terminal"
        }
    }

    /// This build can write and read text/code artifacts. Media, vision, browser and
    /// shell adapters are not implemented, so the UI marks them unavailable instead
    /// of letting a role pretend it used them.
    public var isAvailableNow: Bool {
        switch self {
        case .readFiles, .writeFiles, .listFiles, .review:
            return true
        case .generateImage, .inspectImage, .generate3D, .blenderScene, .webSearch, .shell:
            return false
        }
    }

    public var availabilityNote: String? {
        isAvailableNow ? nil : "Adapter not installed in this build"
    }
}

public struct AgentRole: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var title: String
    public var kind: AgentRoleKind
    public var mission: String
    public var modelID: String?
    public var tools: [AgentTool]
    public var maxConcurrentJobs: Int
    public var reportsTo: String?
    public var color: AgentRoleColor
    public var symbol: String
    public var temperature: Double
    public var enabled: Bool

    public init(
        id: String = UUID().uuidString.lowercased(),
        name: String,
        title: String? = nil,
        kind: AgentRoleKind,
        mission: String? = nil,
        modelID: String? = nil,
        tools: [AgentTool]? = nil,
        maxConcurrentJobs: Int = 1,
        reportsTo: String? = nil,
        color: AgentRoleColor? = nil,
        symbol: String? = nil,
        temperature: Double = 0.7,
        enabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.title = title ?? kind.title
        self.kind = kind
        self.mission = mission ?? kind.defaultMission
        self.modelID = modelID
        self.tools = tools ?? kind.defaultTools
        self.maxConcurrentJobs = min(8, max(1, maxConcurrentJobs))
        self.reportsTo = reportsTo
        self.color = color ?? kind.defaultColor
        self.symbol = symbol ?? kind.symbol
        self.temperature = min(2.0, max(0.0, temperature))
        self.enabled = enabled
    }

    public var availableToolCount: Int {
        tools.filter(\.isAvailableNow).count
    }
}
