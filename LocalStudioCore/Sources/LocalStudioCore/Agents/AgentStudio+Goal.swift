import Foundation

extension AgentStudio {
    public func setTeamGoal(_ goal: String) {
        guard var team = selectedTeam, !isRunning, !isPlanning else { return }
        team.goal = goal
        team.updatedAt = Date()
        replace(team)
        lastError = nil
        save()
    }

    /// The goal editor is a draft until it is saved. Debounce writes so typing does
    /// not turn into one JSON snapshot per keystroke, while still surviving a quit.
    public func updateGoalDraft(_ text: String) {
        let teamID = selectedTeamID
        goalDraft = text
        goalSaveTask?.cancel()
        goalSaveTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard !Task.isCancelled, let self,
                  self.selectedTeamID == teamID,
                  self.goalDraft == text else { return }
            self.setTeamGoal(text)
        }
    }
}
