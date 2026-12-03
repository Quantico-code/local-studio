import Foundation

/// Asks the orchestrator role to turn a goal into a dependency graph. The plan is
/// validated before any job exists, so a malformed model response cannot corrupt the
/// team or start a cycle.
public struct AgentPlanner: Sendable {
    public let team: AgentTeam
    public let modelName: String
    public let priorJobs: [AgentJob]
    private let client: OpenAIClient

    public init(team: AgentTeam, session: EngineSession, modelName: String, priorJobs: [AgentJob] = []) {
        self.team = team
        self.modelName = modelName
        self.priorJobs = priorJobs
        self.client = OpenAIClient(baseURL: session.baseURL, apiKey: session.apiKey)
    }

    public func plan(goal: String) async throws -> AgentPlan {
        guard let orchestrator = team.orchestrator else {
            throw AgentPlannerError.noOrchestrator
        }
        let requestID = UUID()
        let stream = client.stream(
            requestID: requestID,
            model: modelName,
            messages: [
                ChatTurn(role: "system", content: systemPrompt(orchestrator: orchestrator)),
                ChatTurn(role: "user", content: "GOAL:\n\(goal)")
            ],
            options: GenerationOptions(
                temperature: 0.4,
                topP: 0.95,
                topK: 20,
                maxTokens: 4_096,
                includeUsage: true
            )
        )

        var content = ""
        for try await delta in stream {
            try Task.checkCancellation()
            if case .content(let text) = delta {
                content.append(text)
            }
        }

        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AgentPlannerError.emptyResponse
        }
        guard let candidate = AgentOutputParser.jsonCandidate(from: content),
              let data = candidate.data(using: .utf8),
              let payload = try? JSONDecoder().decode(PlanPayload.self, from: data) else {
            throw AgentPlannerError.invalidJSON
        }

        let plan = AgentPlan(
            summary: payload.summary.isEmpty ? "Planned \(payload.jobs.count) jobs." : payload.summary,
            jobs: payload.jobs.map { job in
                AgentPlanJob(
                    title: job.title,
                    brief: job.brief,
                    roleID: job.roleID,
                    dependsOn: job.dependsOn ?? [],
                    priority: job.priority ?? 0,
                    reviewerRoleID: job.reviewerRoleID
                )
            }
        )

        do {
            try AgentPlanValidator.validate(plan, roles: team.roles)
        } catch let error as AgentPlanValidationError {
            throw AgentPlannerError.invalidPlan(error)
        }
        return plan
    }

    private func systemPrompt(orchestrator: AgentRole) -> String {
        let roleList = team.roles
            .filter(\.enabled)
            .map { role in
                "- \(role.id): \(role.name) (\(role.title)). \(role.mission)"
            }
            .joined(separator: "\n")

        return """
        You are \(orchestrator.name), the orchestrator of the \(team.name) team.
        Team goal context: \(team.goal.isEmpty ? "Not set yet." : team.goal)

        Previous jobs on this team (a replan may use these; do not blindly repeat
        completed work, and resolve failures explicitly):
        \(previousContext)

        Your job is to produce a dependency-aware production plan. Assign the smallest
        qualified specialist for each job. Root jobs have no dependencies. A job may
        depend on at most a few earlier jobs. Do not create cycles. Do not create a job
        that duplicates another job. The plan should produce a coherent vertical slice,
        not a wish list.

        Available roles:
        \(roleList)

        Return exactly one JSON object, with no prose outside it:
        {
          "summary": "one paragraph explaining the production order and risks",
          "jobs": [
            {
              "title": "short imperative title",
              "brief": "concrete deliverable, constraints, and acceptance check",
              "roleID": "one of the ids above",
              "dependsOn": [0, 1],
              "priority": 0,
              "reviewerRoleID": "optional role id"
            }
          ]
        }

        Rules:
        - Use index numbers in dependsOn, referring to positions in this jobs array.
        - The first job(s) must have no dependencies.
        - A review job should depend on the work it reviews.
        - Media roles may produce prompt/spec packages; do not assume a media runtime.
        - 4 to 12 jobs is a good vertical-slice plan. Never exceed 24.
        """
    }

    private var previousContext: String {
        guard !priorJobs.isEmpty else { return "This is the first plan." }
        return priorJobs.suffix(8).map { job in
            let outcome = job.summary ?? job.error ?? "No result recorded."
            let artifacts = job.artifacts.prefix(4).map(\.name).joined(separator: ", ")
            return "- [\(job.status.title)] \(job.title) (\(job.roleID)): \(outcome). Artifacts: \(artifacts.isEmpty ? "none" : artifacts)"
        }.joined(separator: "\n")
    }
}

private struct PlanPayload: Decodable {
    struct Job: Decodable {
        var title: String
        var brief: String
        var roleID: String
        var dependsOn: [Int]?
        var priority: Int?
        var reviewerRoleID: String?
    }

    var summary: String
    var jobs: [Job]
}

public enum AgentPlannerError: LocalizedError, Sendable, Equatable {
    case noOrchestrator
    case emptyResponse
    case invalidJSON
    case invalidPlan(AgentPlanValidationError)

    public var errorDescription: String? {
        switch self {
        case .noOrchestrator:
            return "The team has no enabled orchestrator."
        case .emptyResponse:
            return "The orchestrator returned no plan."
        case .invalidJSON:
            return "The orchestrator did not return the required JSON plan."
        case .invalidPlan(let error):
            return "The orchestrator plan is invalid: \(error)."
        }
    }
}
