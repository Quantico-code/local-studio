import Foundation

public enum AgentJobStatus: String, Codable, CaseIterable, Sendable {
    case queued
    case blocked
    case running
    case completed
    case failed
    case cancelled

    public var title: String {
        switch self {
        case .queued: return "Queued"
        case .blocked: return "Blocked"
        case .running: return "Running"
        case .completed: return "Done"
        case .failed: return "Failed"
        case .cancelled: return "Cancelled"
        }
    }

    public var isTerminal: Bool {
        switch self {
        case .completed, .failed, .cancelled: return true
        case .queued, .blocked, .running: return false
        }
    }
}

public enum AgentJobOrigin: String, Codable, Sendable {
    case user
    case orchestrator
    case handoff
    case review

    public var title: String {
        switch self {
        case .user: return "Added by you"
        case .orchestrator: return "Planned"
        case .handoff: return "Handoff"
        case .review: return "Review"
        }
    }
}

public enum AgentArtifactKind: String, Codable, CaseIterable, Sendable {
    case text
    case code
    case plan
    case review
    case prompt
    case image
    case mesh
    case scene
    case file
    case other

    public var title: String {
        rawValue.capitalized
    }

    public static func from(_ value: String) -> AgentArtifactKind {
        let normalized = value.lowercased()
        if let exact = AgentArtifactKind(rawValue: normalized) {
            return exact
        }
        switch normalized {
        case "markdown", "md", "document", "doc": return .text
        case "design", "spec", "brief": return .prompt
        case "source", "script", "json", "yaml", "yml": return .code
        case "model", "3d", "glb", "gltf": return .mesh
        default: return .other
        }
    }

    public var defaultExtension: String {
        switch self {
        case .text, .plan, .review, .prompt: return "md"
        case .code: return "txt"
        case .image: return "png"
        case .mesh: return "glb"
        case .scene: return "json"
        case .file, .other: return "txt"
        }
    }

    /// Binary media needs an adapter that can encode/decode it. Until those adapters
    /// exist, worker text is stored as text rather than mislabeled as a real image or mesh.
    public var isBinary: Bool {
        switch self {
        case .image, .mesh, .scene: return true
        case .text, .code, .plan, .review, .prompt, .file, .other: return false
        }
    }
}

public struct AgentArtifact: Identifiable, Codable, Sendable, Equatable {
    public var id: UUID
    public var jobID: UUID
    public var producerRoleID: String
    public var name: String
    public var kind: AgentArtifactKind
    public var path: String
    public var mimeType: String
    public var bytes: UInt64
    public var summary: String?
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        jobID: UUID,
        producerRoleID: String,
        name: String,
        kind: AgentArtifactKind,
        path: String,
        mimeType: String = "text/markdown",
        bytes: UInt64 = 0,
        summary: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.jobID = jobID
        self.producerRoleID = producerRoleID
        self.name = name
        self.kind = kind
        self.path = path
        self.mimeType = mimeType
        self.bytes = bytes
        self.summary = summary
        self.createdAt = createdAt
    }
}

public struct AgentJob: Identifiable, Codable, Sendable, Equatable {
    public var id: UUID
    public var teamID: String
    public var title: String
    public var brief: String
    public var roleID: String
    public var status: AgentJobStatus
    public var priority: Int
    public var dependsOn: [UUID]
    public var origin: AgentJobOrigin
    public var reviewerRoleID: String?
    public var createdAt: Date
    public var startedAt: Date?
    public var finishedAt: Date?
    public var summary: String?
    public var error: String?
    public var artifacts: [AgentArtifact]
    public var attempt: Int

    public init(
        id: UUID = UUID(),
        teamID: String,
        title: String,
        brief: String,
        roleID: String,
        status: AgentJobStatus = .queued,
        priority: Int = 0,
        dependsOn: [UUID] = [],
        origin: AgentJobOrigin = .orchestrator,
        reviewerRoleID: String? = nil,
        createdAt: Date = Date(),
        startedAt: Date? = nil,
        finishedAt: Date? = nil,
        summary: String? = nil,
        error: String? = nil,
        artifacts: [AgentArtifact] = [],
        attempt: Int = 0
    ) {
        self.id = id
        self.teamID = teamID
        self.title = title
        self.brief = brief
        self.roleID = roleID
        self.status = status
        self.priority = priority
        self.dependsOn = dependsOn
        self.origin = origin
        self.reviewerRoleID = reviewerRoleID
        self.createdAt = createdAt
        self.startedAt = startedAt
        self.finishedAt = finishedAt
        self.summary = summary
        self.error = error
        self.artifacts = artifacts
        self.attempt = attempt
    }

    public var isTerminal: Bool { status.isTerminal }
}
