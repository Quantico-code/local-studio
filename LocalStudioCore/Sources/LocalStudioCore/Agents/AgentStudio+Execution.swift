import Foundation

extension AgentStudio {
    public func retry(jobID: UUID) {
        guard !isRunning, !isPlanning, let index = jobs.firstIndex(where: { $0.id == jobID }) else { return }
        guard jobs[index].status == .failed || jobs[index].status == .cancelled else { return }
        jobs[index].status = .queued
        jobs[index].error = nil
        jobs[index].startedAt = nil
        jobs[index].finishedAt = nil
        AgentScheduler.markBlocked(&jobs)
        lastError = nil
        save()
    }

    func runLoop(teamID: String, runID: UUID) async {
        guard self.runID == runID, let team = teams.first(where: { $0.id == teamID }) else { return }
        let roleLimits = Dictionary(uniqueKeysWithValues: team.roles.map { ($0.id, $0.maxConcurrentJobs) })
        var activeCount = 0
        var activeByRole: [String: Int] = [:]

        await withTaskGroup(of: AgentJobOutcome.self) { group in
            while !Task.isCancelled, self.runID == runID {
                AgentScheduler.markBlocked(&jobs)
                while activeCount < team.maxConcurrentJobs {
                    let teamJobs = jobs.filter { $0.teamID == teamID }
                    guard let job = AgentScheduler.nextRunnable(
                        in: teamJobs,
                        maxConcurrent: team.maxConcurrentJobs,
                        activeRoleCounts: activeByRole,
                        roleLimits: roleLimits
                    ) else { break }
                    guard let role = team.role(id: job.roleID), role.enabled else {
                        fail(job.id, "The assigned role is missing or disabled.", runID: runID)
                        continue
                    }
                    guard let model = model(for: role) else {
                        fail(job.id, "No local model is available for \(role.name).", runID: runID)
                        continue
                    }
                    do {
                        let session = try await session(for: model, role: role)
                        if Task.isCancelled || self.runID != runID { break }
                        let dependencies = jobs.filter { $0.teamID == teamID && job.dependsOn.contains($0.id) }
                        markRunning(job.id)
                        let worker = AgentWorker(
                            team: team,
                            job: job,
                            role: role,
                            dependencies: dependencies,
                            session: session,
                            modelName: model.displayName,
                            workspaceRoot: workspaceRoot
                        )
                        activeCount += 1
                        activeByRole[role.id, default: 0] += 1
                        group.addTask { await Self.execute(worker, runID: runID) }
                    } catch {
                        guard !Task.isCancelled, self.runID == runID else { break }
                        fail(job.id, error.localizedDescription, runID: runID)
                    }
                }

                if activeCount == 0 { break }
                guard let outcome = await group.next() else { break }
                activeCount -= 1
                activeByRole[outcome.roleID, default: 0] -= 1
                apply(outcome)
            }
            group.cancelAll()
        }

        if self.runID == runID {
            isRunning = false
            runTask = nil
            save()
        }
    }

    func makeJobs(from plan: AgentPlan, team: AgentTeam) -> [AgentJob] {
        let ids = plan.jobs.map { _ in UUID() }
        return plan.jobs.enumerated().map { index, planned in
            AgentJob(
                teamID: team.id,
                title: planned.title,
                brief: planned.brief,
                roleID: planned.roleID,
                priority: planned.priority,
                dependsOn: planned.dependsOn.compactMap { dependency in
                    dependency >= 0 && dependency < ids.count ? ids[dependency] : nil
                },
                origin: .orchestrator,
                reviewerRoleID: planned.reviewerRoleID,
                createdAt: Date().addingTimeInterval(Double(index) / 1_000)
            )
        }
    }

    /// A completed specialist may hand work to another role or request a review. Turn
    /// those signals into bounded, dependency-linked jobs so the team can actually
    /// organize the next step instead of only decorating the activity feed.
    @discardableResult
    func enqueueFollowUps(for source: AgentJob, result: AgentJobResult) -> [AgentJob] {
        guard let team = teams.first(where: { $0.id == source.teamID }) else { return [] }
        let created = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: jobs,
            result: result
        )
        for job in created {
            jobs.append(job)
            addMessage(
                teamID: source.teamID,
                from: source.roleID,
                to: job.roleID,
                jobID: source.id,
                kind: .status,
                content: "Queued \(job.origin.title.lowercased()) work for \(team.role(id: job.roleID)?.name ?? job.roleID)."
            )
        }
        return created
    }

    private nonisolated static func execute(_ worker: AgentWorker, runID: UUID) async -> AgentJobOutcome {
        do {
            let result = try await worker.execute()
            return .success(runID, worker.job.id, worker.role.id, result)
        } catch {
            return .failure(runID, worker.job.id, worker.role.id, error.localizedDescription)
        }
    }
}

enum AgentJobOutcome: Sendable {
    case success(UUID, UUID, String, AgentJobResult)
    case failure(UUID, UUID, String, String)

    var runID: UUID {
        switch self {
        case .success(let runID, _, _, _), .failure(let runID, _, _, _): return runID
        }
    }

    var jobID: UUID {
        switch self {
        case .success(_, let id, _, _), .failure(_, let id, _, _): return id
        }
    }

    var roleID: String {
        switch self {
        case .success(_, _, let roleID, _), .failure(_, _, let roleID, _): return roleID
        }
    }
}
