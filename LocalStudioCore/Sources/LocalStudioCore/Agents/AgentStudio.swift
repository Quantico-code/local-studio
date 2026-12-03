import Foundation
import Observation
import os

/// Observable owner of teams, role configuration, jobs and handoff messages. Actual
/// model work happens in `AgentWorker` tasks; this class is the serialisation point
/// for UI state and the only thing that writes `state.json`.
@MainActor
@Observable
public final class AgentStudio {
    public private(set) var teams: [AgentTeam] = []
    public private(set) var selectedTeamID: String?
    public internal(set) var jobs: [AgentJob] = []
    public private(set) var messages: [AgentMessage] = []
    public private(set) var isPlanning = false
    public internal(set) var isRunning = false
    public internal(set) var lastError: String?
    public private(set) var lastPlanSummary: String?
    public var goalDraft = ""
    public let enginePool: AgentEnginePool

    @ObservationIgnored private let engines: EngineManager
    @ObservationIgnored private let library: ModelLibrary
    @ObservationIgnored let stateURL: URL
    @ObservationIgnored let workspaceRoot: URL
    @ObservationIgnored var runTask: Task<Void, Never>?
    @ObservationIgnored var runID: UUID?
    @ObservationIgnored var goalSaveTask: Task<Void, Never>?
    @ObservationIgnored let logger = Logger(subsystem: AppIdentity.bundleIdentifier, category: "agents")

    public init(paths: AppPaths, engines: EngineManager, library: ModelLibrary) {
        self.engines = engines
        self.library = library
        self.stateURL = paths.agentsDirectory.appendingPathComponent("state.json")
        self.workspaceRoot = paths.agentsDirectory.appendingPathComponent("workspace", isDirectory: true)
        self.enginePool = AgentEnginePool(
            runtimeDirectory: paths.runtimesDirectory,
            logDirectory: paths.logsDirectory
        )
    }

    public var selectedTeam: AgentTeam? {
        guard let selectedTeamID else { return nil }
        return teams.first { $0.id == selectedTeamID }
    }

    public var roles: [AgentRole] { selectedTeam?.roles ?? [] }

    public var orchestrator: AgentRole? { selectedTeam?.orchestrator }

    public var selectedTeamJobs: [AgentJob] {
        guard let selectedTeamID else { return [] }
        return jobs.filter { $0.teamID == selectedTeamID }
    }

    public var availableModels: [LocalModel] { library.models }

    public var canRun: Bool {
        !isRunning && !isPlanning && selectedTeam != nil && !selectedTeamJobs.isEmpty
    }

    public func jobs(with status: AgentJobStatus) -> [AgentJob] {
        selectedTeamJobs.filter { $0.status == status }
    }

    public func role(id: String?) -> AgentRole? {
        selectedTeam?.role(id: id)
    }

    public func job(id: UUID) -> AgentJob? {
        jobs.first { $0.id == id }
    }

    public func load() {
        guard let data = try? Data(contentsOf: stateURL) else { return }
        do {
            let snapshot = try JSONDecoder.studio.decode(Snapshot.self, from: data)
            teams = snapshot.teams
            selectedTeamID = snapshot.selectedTeamID
            jobs = snapshot.jobs
            messages = snapshot.messages
            lastPlanSummary = snapshot.lastPlanSummary
            if let selectedTeamID, !teams.contains(where: { $0.id == selectedTeamID }) {
                self.selectedTeamID = teams.first?.id
            } else if selectedTeamID == nil {
                self.selectedTeamID = teams.first?.id
            }
            let storedGoal = snapshot.goalDraft ?? ""
            goalDraft = storedGoal.isEmpty ? (selectedTeam?.goal ?? "") : storedGoal
            recoverInterruptedJobs()
        } catch {
            logger.error("Agent state unreadable: \(error.localizedDescription, privacy: .public)")
            lastError = "The agent team state could not be read."
        }
    }

    public func createGameStudioTeam() {
        guard !isRunning, !isPlanning else { return }
        var team = AgentTeam.gameStudioTemplate()
        if teams.contains(where: { $0.id == team.id }) {
            team.id = UUID().uuidString.lowercased()
        }
        teams.append(team)
        selectedTeamID = team.id
        goalDraft = team.goal
        lastError = nil
        addMessage(teamID: team.id, from: team.orchestratorRoleID, kind: .decision, content: "Game Studio template created. Set a goal, then ask the orchestrator to plan.")
        save()
    }

    public func selectTeam(id: String) {
        guard !isRunning, !isPlanning else { return }
        selectedTeamID = id
        goalDraft = selectedTeam?.goal ?? ""
        lastError = nil
        save()
    }

    @discardableResult
    public func addRole(kind: AgentRoleKind) -> String? {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return nil }
        let role = AgentRole(name: uniqueRoleName(kind.title, team: team), kind: kind, reportsTo: team.orchestratorRoleID)
        team.roles.append(role)
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
        return role.id
    }

    @discardableResult
    public func updateRole(_ role: AgentRole) -> Bool {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return false }
        guard let index = team.roles.firstIndex(where: { $0.id == role.id }) else { return false }
        team.roles[index] = role
        team.updatedAt = Date()
        do {
            try team.validate()
            replace(team)
            lastError = nil
            save()
            return true
        } catch {
            lastError = "Role not saved: \(error)"
            return false
        }
    }

    public func deleteRole(id: String) {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return }
        guard id != team.orchestratorRoleID else {
            lastError = "Choose a different orchestrator before deleting this role."
            return
        }
        guard !selectedTeamJobs.contains(where: { $0.roleID == id && !$0.status.isTerminal }) else {
            lastError = "This role still owns active jobs."
            return
        }
        team.roles.removeAll { $0.id == id }
        for index in team.roles.indices where team.roles[index].reportsTo == id {
            team.roles[index].reportsTo = team.orchestratorRoleID
        }
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
    }

    public func setOrchestrator(roleID: String) {
        guard var team = selectedTeam, !isRunning, !isPlanning, let role = team.role(id: roleID), role.enabled else { return }
        team.orchestratorRoleID = roleID
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
    }

    public func addMessage(teamID: String, from: String, to: String? = nil, jobID: UUID? = nil, kind: AgentMessageKind, content: String) {
        messages.append(AgentMessage(teamID: teamID, fromRoleID: from, toRoleID: to, jobID: jobID, kind: kind, content: content))
        if messages.count > 400 { messages.removeFirst(messages.count - 400) }
    }

    public func plan(goal: String) async {
        let trimmed = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !isPlanning, !isRunning, let team = selectedTeam, !trimmed.isEmpty else { return }
        guard let orchestrator, orchestrator.enabled else {
            lastError = "The team has no enabled orchestrator."
            return
        }
        guard !selectedTeamJobs.contains(where: { $0.status == .running }) else {
            lastError = "Stop the running team before replacing its plan."
            return
        }
        guard let model = model(for: orchestrator) else {
            lastError = "Add a GGUF in Models or Chat before planning."
            return
        }

        isPlanning = true
        lastError = nil
        lastPlanSummary = nil
        goalDraft = trimmed
        var updatedTeam = team
        updatedTeam.goal = trimmed
        updatedTeam.updatedAt = Date()
        replace(updatedTeam)

        do {
            let session = try await session(for: model, role: orchestrator)
            let planner = AgentPlanner(
                team: updatedTeam,
                session: session,
                modelName: model.displayName,
                priorJobs: selectedTeamJobs
            )
            let plan = try await planner.plan(goal: trimmed)
            let newJobs = makeJobs(from: plan, team: updatedTeam)
            jobs.removeAll { $0.teamID == updatedTeam.id }
            jobs.append(contentsOf: newJobs)
            lastPlanSummary = plan.summary
            lastError = nil
            addMessage(teamID: updatedTeam.id, from: orchestrator.id, kind: .decision, content: plan.summary)
            save()
        } catch {
            if Task.isCancelled {
                lastError = nil
                addMessage(teamID: updatedTeam.id, from: orchestrator.id, kind: .status, content: "Planning cancelled.")
            } else {
                lastError = error.localizedDescription
                addMessage(teamID: updatedTeam.id, from: orchestrator.id, kind: .error, content: error.localizedDescription)
            }
            savePreservingError()
        }
        isPlanning = false
    }

    public func run() {
        guard runTask == nil, !isPlanning, var team = selectedTeam, !selectedTeamJobs.isEmpty else { return }
        guard !selectedTeamJobs.allSatisfy({ $0.status.isTerminal }) else {
            lastError = "Add or replan work before running the team."
            return
        }
        let currentGoal = goalDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if !currentGoal.isEmpty, team.goal != currentGoal {
            team.goal = currentGoal
            team.updatedAt = Date()
            replace(team)
            save()
        }
        isRunning = true
        lastError = nil
        let runID = UUID()
        self.runID = runID
        runTask = Task { @MainActor [weak self] in
            await self?.runLoop(teamID: team.id, runID: runID)
        }
    }

    public func stop() {
        runID = nil
        runTask?.cancel()
        runTask = nil
        isRunning = false
        for index in jobs.indices where jobs[index].teamID == selectedTeamID && jobs[index].status == .running {
            jobs[index].status = .cancelled
            jobs[index].finishedAt = Date()
        }
        save()
    }

    public func clearFinishedJobs() {
        guard !isRunning else { return }
        let openDependencies = Set(selectedTeamJobs
            .filter { !$0.status.isTerminal }
            .flatMap(\.dependsOn))
        jobs.removeAll {
            $0.teamID == selectedTeamID && $0.status.isTerminal && !openDependencies.contains($0.id)
        }
        lastError = nil
        save()
    }

    public func stopEngines() async {
        await enginePool.stopAll()
    }

    func markRunning(_ id: UUID) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        jobs[index].status = .running
        jobs[index].startedAt = Date()
        jobs[index].attempt += 1
        jobs[index].error = nil
        save()
    }
    func apply(_ outcome: AgentJobOutcome) {
        guard self.runID == outcome.runID,
              let index = jobs.firstIndex(where: { $0.id == outcome.jobID }),
              jobs[index].status != .cancelled else { return }
        jobs[index].finishedAt = Date()
        switch outcome {
        case .success(_, _, _, let result):
            jobs[index].status = .completed
            jobs[index].summary = result.summary
            jobs[index].artifacts = result.artifacts
            jobs[index].error = nil
            let followUps = enqueueFollowUps(for: jobs[index], result: result)
            if let to = result.handoffToRoleID, let message = result.handoffMessage, !message.isEmpty {
                addMessage(
                    teamID: jobs[index].teamID,
                    from: jobs[index].roleID,
                    to: to,
                    jobID: jobs[index].id,
                    kind: .handoff,
                    content: message
                )
            }
            if let reviewer = jobs[index].reviewerRoleID,
               let role = teams.first(where: { $0.id == jobs[index].teamID })?.role(id: reviewer),
               role.enabled,
               !followUps.contains(where: { $0.origin == .review && $0.roleID == reviewer }) {
                addMessage(
                    teamID: jobs[index].teamID,
                    from: jobs[index].roleID,
                    to: reviewer,
                    jobID: jobs[index].id,
                    kind: .reviewRequest,
                    content: "Review requested: \(jobs[index].title) — \(result.summary)"
                )
            }
        case .failure(_, _, _, let error):
            jobs[index].status = .failed
            jobs[index].error = error
            addMessage(
                teamID: jobs[index].teamID,
                from: jobs[index].roleID,
                jobID: jobs[index].id,
                kind: .error,
                content: "\(jobs[index].title): \(error)"
            )
        }
        addMessage(
            teamID: jobs[index].teamID,
            from: jobs[index].roleID,
            jobID: jobs[index].id,
            kind: .status,
            content: jobs[index].status == .completed
                ? "Completed \(jobs[index].title)"
                : "Failed \(jobs[index].title)"
        )
        save()
    }
    func fail(_ id: UUID, _ message: String, runID: UUID? = nil) {
        guard runID == nil || self.runID == runID else { return }
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        guard jobs[index].status != .cancelled else { return }
        jobs[index].status = .failed
        jobs[index].error = message
        jobs[index].finishedAt = Date()
        addMessage(teamID: jobs[index].teamID, from: jobs[index].roleID, jobID: id, kind: .error, content: message)
        save()
    }

    public func model(for role: AgentRole) -> LocalModel? {
        library.model(id: role.modelID)
            ?? library.model(id: selectedTeam?.defaultModelID)
            ?? library.models.first
    }

    public func modelName(for role: AgentRole) -> String {
        model(for: role)?.displayName ?? "No local model"
    }

    func session(for model: LocalModel, role: AgentRole) async throws -> EngineSession {
        let slots = roles
            .filter { self.model(for: $0)?.id == model.id }
            .reduce(0) { $0 + $1.maxConcurrentJobs }
        return try await enginePool.session(
            for: model,
            binaryURL: engines.installation?.binaryURL,
            contextSize: model.contextWindow,
            parallelSlots: min(4, max(1, slots))
        )
    }

    func replace(_ team: AgentTeam) {
        guard let index = teams.firstIndex(where: { $0.id == team.id }) else { return }
        teams[index] = team
        if selectedTeamID == team.id { goalDraft = team.goal }
    }
    private func uniqueRoleName(_ base: String, team: AgentTeam) -> String {
        var candidate = base
        var suffix = 2
        while team.roles.contains(where: { $0.name == candidate }) {
            candidate = "\(base) \(suffix)"
            suffix += 1
        }
        return candidate
    }
}
