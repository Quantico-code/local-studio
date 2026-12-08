import Foundation

/// Who did the work. The UI colours these chips and the review reads them, so an
/// agent never appears to have done a job it did not run.
public enum ForgeActor: String, Codable, CaseIterable, Sendable {
    case freebuff
    case qwen
    case flux
    case trellis
    case capture

    public var name: String {
        switch self {
        case .freebuff: return "Freebuff"
        case .qwen: return "Qwen 4"
        case .flux: return "Flux"
        case .trellis: return "Trellis.2"
        case .capture: return "Capture"
        }
    }

    public var role: String {
        switch self {
        case .freebuff: return "director"
        case .qwen: return "asset agent"
        case .flux: return "image model"
        case .trellis: return "mesh model"
        case .capture: return "local render"
        }
    }
}

public enum ForgeStepKind: String, Codable, CaseIterable, Sendable {
    case brief
    case interpret
    case concept
    case textures
    case mesh
    case captures
    case review
    case critique
    case revise
    case lock
    case blocked

    public var title: String {
        switch self {
        case .brief: return "Write the asset brief"
        case .interpret: return "Read the brief and plan the build"
        case .concept: return "Draw the approved concept frame"
        case .textures: return "Lay out the material sheet"
        case .mesh: return "Generate the mesh"
        case .captures: return "Capture the turntable views"
        case .review: return "Compare captures to the sheet"
        case .critique: return "Write notes for Qwen 4"
        case .revise: return "Apply the notes and rebuild"
        case .lock: return "Lock the asset"
        case .blocked: return "Escalate to you"
        }
    }

    public var actor: ForgeActor {
        switch self {
        case .brief, .review, .critique, .lock, .blocked: return .freebuff
        case .interpret, .revise: return .qwen
        case .concept, .textures: return .flux
        case .mesh: return .trellis
        case .captures: return .capture
        }
    }

    /// Ticks the step takes at the runner's pace. Rendering steps take longer,
    /// just as they would against a real engine.
    public var ticks: Int {
        switch self {
        case .brief: return 3
        case .interpret: return 4
        case .concept: return 7
        case .textures: return 5
        case .mesh: return 8
        case .captures: return 6
        case .review: return 5
        case .critique: return 3
        case .revise: return 3
        case .lock: return 2
        case .blocked: return 2
        }
    }
}

public enum ForgeStepStatus: String, Codable, Sendable {
    case pending
    case running
    case done
    case failed
    case skipped

    public var isTerminal: Bool { self == .done || self == .failed || self == .skipped }
}

public enum ForgeArtifactKind: String, Codable, Sendable {
    case concept
    case textureSheet
    case capture
    case proxyMesh
    case contactSheet
    case note

    public var title: String {
        switch self {
        case .concept: return "Concept frame"
        case .textureSheet: return "Material sheet"
        case .capture: return "Capture"
        case .proxyMesh: return "Preview mesh"
        case .contactSheet: return "Contact sheet"
        case .note: return "Note"
        }
    }
}

public struct ForgeArtifact: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var kind: ForgeArtifactKind
    public var label: String
    public var caption: String
    public var path: String?

    public init(
        id: UUID = UUID(),
        kind: ForgeArtifactKind,
        label: String,
        caption: String,
        path: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.label = label
        self.caption = caption
        self.path = path
    }

    public var url: URL? { path.map { URL(fileURLWithPath: $0) } }
}

public struct ForgeStep: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var kind: ForgeStepKind
    public var status: ForgeStepStatus
    /// What was sent and what came back. The UI's disclosure shows this verbatim.
    public var detail: String
    /// The exact prompt or command, kept separate so it can be copied.
    public var prompt: String?
    public var progress: Double
    public var attempt: Int
    public var startedAt: Date?
    public var finishedAt: Date?
    public var artifacts: [ForgeArtifact]

    public init(
        id: UUID = UUID(),
        kind: ForgeStepKind,
        status: ForgeStepStatus = .pending,
        detail: String,
        prompt: String? = nil,
        progress: Double = 0,
        attempt: Int = 1,
        startedAt: Date? = nil,
        finishedAt: Date? = nil,
        artifacts: [ForgeArtifact] = []
    ) {
        self.id = id
        self.kind = kind
        self.status = status
        self.detail = detail
        self.prompt = prompt
        self.progress = progress
        self.attempt = attempt
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.artifacts = artifacts
    }

    public var actor: ForgeActor { kind.actor }

    public var duration: Double? {
        guard let startedAt, let finishedAt else { return nil }
        return max(0, finishedAt.timeIntervalSince(startedAt))
    }

    public var primaryImage: ForgeArtifact? {
        artifacts.first { $0.kind == .concept || $0.kind == .textureSheet || $0.kind == .capture }
    }
}
