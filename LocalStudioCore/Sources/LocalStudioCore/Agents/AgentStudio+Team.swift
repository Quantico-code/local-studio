import Foundation

extension AgentStudio {
    public func setTeamModel(_ modelID: String?) {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return }
        team.defaultModelID = modelID
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
    }

    public func setMaxConcurrentJobs(_ count: Int) {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return }
        team.maxConcurrentJobs = min(12, max(1, count))
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
    }
}
