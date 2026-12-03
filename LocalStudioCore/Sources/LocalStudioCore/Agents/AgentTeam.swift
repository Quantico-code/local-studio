import Foundation

public struct AgentTeam: Identifiable, Codable, Sendable, Equatable {
    public var id: String
    public var name: String
    public var goal: String
    public var roles: [AgentRole]
    public var orchestratorRoleID: String
    public var defaultModelID: String?
    public var maxConcurrentJobs: Int
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: String = UUID().uuidString.lowercased(),
        name: String,
        goal: String = "",
        roles: [AgentRole],
        orchestratorRoleID: String,
        defaultModelID: String? = nil,
        maxConcurrentJobs: Int = 4,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.goal = goal
        self.roles = roles
        self.orchestratorRoleID = orchestratorRoleID
        self.defaultModelID = defaultModelID
        self.maxConcurrentJobs = min(12, max(1, maxConcurrentJobs))
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    public var orchestrator: AgentRole? {
        roles.first { $0.id == orchestratorRoleID }
    }

    public func role(id: String?) -> AgentRole? {
        guard let id else { return nil }
        return roles.first { $0.id == id }
    }

    public func validate() throws {
        guard !roles.isEmpty else { throw AgentTeamError.noRoles }
        var ids = Set<String>()
        for role in roles {
            guard ids.insert(role.id).inserted else {
                throw AgentTeamError.duplicateRoleID(role.id)
            }
        }
        guard let orchestrator else {
            throw AgentTeamError.unknownOrchestrator(orchestratorRoleID)
        }
        guard orchestrator.enabled else {
            throw AgentTeamError.disabledOrchestrator
        }
        for role in roles {
            if let reportsTo = role.reportsTo, !ids.contains(reportsTo) {
                throw AgentTeamError.unknownReportsTo("\(role.id)/\(reportsTo)")
            }
            if role.id == role.reportsTo {
                throw AgentTeamError.selfReport(role.id)
            }
        }
    }

    public static func gameStudioTemplate() -> AgentTeam {
        let director = AgentRole(
            id: "director",
            name: "Studio Director",
            title: "Orchestrator",
            kind: .orchestrator,
            mission: "You are the studio director. Decompose the game brief into a dependency-aware plan, choose the smallest qualified specialist for each job, and keep the team unblocked. Every job needs a concrete deliverable. Do not assign yourself specialist production work unless it is integration.",
            tools: [.readFiles, .review],
            maxConcurrentJobs: 3,
            color: .amber
        )
        let artDirector = AgentRole(
            id: "art-director",
            name: "Art Director",
            title: "Visual direction",
            kind: .artDirector,
            mission: "You own a coherent art direction. Read the brief and reference notes, write a compact art bible, and review every visual deliverable against silhouette, palette, materials, camera and readability. Resolve conflicts with a decision, not a list of options.",
            tools: [.readFiles, .inspectImage, .review, .writeFiles],
            maxConcurrentJobs: 2,
            reportsTo: director.id,
            color: .magenta
        )
        let researcher = AgentRole(
            id: "reference-researcher",
            name: "Reference Researcher",
            title: "References and constraints",
            kind: .researcher,
            mission: "Collect concrete references and production constraints for the current target. Separate observed facts from taste. Return a reference board brief with source links, what to imitate, what to avoid, and asset-format constraints.",
            tools: [.webSearch, .readFiles, .writeFiles, .inspectImage],
            maxConcurrentJobs: 2,
            reportsTo: artDirector.id,
            color: .blue
        )
        let conceptArtist = AgentRole(
            id: "concept-artist",
            name: "Concept Artist",
            title: "2D visual development",
            kind: .conceptArtist,
            mission: "Turn the art direction into precise image briefs and, when an image runtime is installed, images. Specify camera, framing, silhouette, palette, materials, lighting, scale and negative constraints. If no image runtime exists, ship the prompt pack and say exactly what is missing.",
            tools: [.generateImage, .readFiles, .writeFiles],
            maxConcurrentJobs: 2,
            reportsTo: artDirector.id,
            color: .violet
        )
        let modeler = AgentRole(
            id: "3d-modeler",
            name: "3D Modeller",
            title: "3D production",
            kind: .modeler3D,
            mission: "Turn approved concept art into production-ready 3D briefs: dimensions, topology, material slots, pivots, collision, LODs, texture sets and export format. When a 3D runtime is installed, use it; otherwise return a build-ready spec and an explicit runtime requirement.",
            tools: [.generate3D, .blenderScene, .writeFiles, .readFiles, .inspectImage],
            maxConcurrentJobs: 2,
            reportsTo: artDirector.id,
            color: .cyan
        )
        let technicalArtist = AgentRole(
            id: "technical-artist",
            name: "Technical Artist",
            title: "Art-to-engine bridge",
            kind: .technicalArtist,
            mission: "Define import settings, shaders, rigs, naming, scale, collision and performance budgets. Review assets for engine readiness and hand engineering a contract it can implement without guessing.",
            tools: [.inspectImage, .blenderScene, .writeFiles, .readFiles],
            maxConcurrentJobs: 2,
            reportsTo: modeler.id,
            color: .green
        )
        let engineer = AgentRole(
            id: "gameplay-engineer",
            name: "Gameplay Engineer",
            title: "Playable systems",
            kind: .engineer,
            mission: "Build the playable vertical slice. Produce complete, runnable code and data files, keep dependencies explicit, and never claim a build, test or play session ran unless it actually did. Prefer small files and a clear run command.",
            tools: [.readFiles, .writeFiles, .listFiles],
            maxConcurrentJobs: 2,
            reportsTo: director.id,
            color: .mint
        )
        let critic = AgentRole(
            id: "qa-critic",
            name: "QA Critic",
            title: "Acceptance and defects",
            kind: .critic,
            mission: "Review the integrated slice against the brief. Report blocking defects first, each with a reproduction or a concrete acceptance check. Then list polish. Do not approve work that has not been inspected.",
            tools: [.readFiles, .inspectImage, .review],
            maxConcurrentJobs: 2,
            reportsTo: director.id,
            color: .slate
        )

        return AgentTeam(
            id: "game-studio",
            name: "Game Studio",
            goal: "Build a playable vertical slice that proves the core loop, with a coherent visual direction and production-ready assets.",
            roles: [
                director,
                artDirector,
                researcher,
                conceptArtist,
                modeler,
                technicalArtist,
                engineer,
                critic
            ],
            orchestratorRoleID: director.id,
            maxConcurrentJobs: 4
        )
    }
}

public enum AgentTeamError: Error, Equatable, Sendable {
    case noRoles
    case duplicateRoleID(String)
    case unknownOrchestrator(String)
    case disabledOrchestrator
    case unknownReportsTo(String)
    case selfReport(String)
}
