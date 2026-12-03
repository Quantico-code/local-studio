import Foundation
import os

extension AgentStudio {
    /// Every mutation persists a complete snapshot. The file is atomic, so a crash
    /// cannot leave a half-written team that fails to load on next launch.
    public func save() {
        do {
            try FileManager.default.createDirectory(
                at: stateURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let snapshot = Snapshot(
                schemaVersion: 1,
                teams: teams,
                selectedTeamID: selectedTeamID,
                jobs: jobs,
                messages: messages,
                lastPlanSummary: lastPlanSummary,
                goalDraft: goalDraft,
                updatedAt: Date()
            )
            try JSONEncoder.studio.encode(snapshot).write(to: stateURL, options: .atomic)
        } catch {
            lastError = error.localizedDescription
            logger.error("Failed to save agent state: \(error.localizedDescription, privacy: .public)")
        }
    }

    func savePreservingError() {
        let error = lastError
        save()
        lastError = error
    }

    /// A snapshot can contain jobs that were `running` when the app exited. No
    /// worker survived that process, so leaving them running would strand the board.
    func recoverInterruptedJobs() {
        var recovered = false
        for index in jobs.indices where jobs[index].status == .running {
            jobs[index].status = .cancelled
            jobs[index].finishedAt = Date()
            jobs[index].error = "The app stopped while this job was running."
            recovered = true
        }
        if recovered { save() }
    }
}

struct Snapshot: Codable {
    var schemaVersion: Int
    var teams: [AgentTeam]
    var selectedTeamID: String?
    var jobs: [AgentJob]
    var messages: [AgentMessage]
    var lastPlanSummary: String?
    var goalDraft: String?
    var updatedAt: Date
}
