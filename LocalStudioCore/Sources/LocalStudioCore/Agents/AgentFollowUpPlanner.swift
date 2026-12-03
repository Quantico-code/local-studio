import Foundation

/// Turns a worker's handoff/review signal into concrete jobs. Pure so the bounded
/// cooperation rules can be tested without an engine, scheduler or SwiftUI.
public enum AgentFollowUpPlanner {
    public static func makeJobs(
        source: AgentJob,
        team: AgentTeam,
        existing: [AgentJob],
        result: AgentJobResult,
        maximum: Int = 8
    ) -> [AgentJob] {
        guard source.status == .completed,
              let sourceRole = team.role(id: source.roleID) else { return [] }

        var created: [AgentJob] = []
        var followUpCount = existing.filter {
            $0.teamID == team.id && ($0.origin == .handoff || $0.origin == .review)
        }.count
        guard followUpCount < maximum else { return [] }

        if let targetID = result.handoffToRoleID,
           let target = team.role(id: targetID),
           target.enabled,
           target.id != source.roleID,
           !existing.contains(where: {
               $0.teamID == team.id && $0.roleID == targetID && $0.dependsOn.contains(source.id)
           }) {
            let message = result.handoffMessage?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            created.append(AgentJob(
                teamID: team.id,
                title: "Follow-up: \(source.title)",
                brief: "\(sourceRole.name) handed this work to \(target.name).\n\nHandoff:\n\(message.isEmpty ? "Use the source summary and artifacts." : message)\n\nSource summary:\n\(result.summary)\n\nInspect the source artifacts and produce the next concrete deliverable.",
                roleID: targetID,
                dependsOn: [source.id],
                origin: .handoff
            ))
            followUpCount += 1
        }

        if followUpCount < maximum,
           let reviewerID = source.reviewerRoleID,
           let reviewer = team.role(id: reviewerID),
           reviewer.enabled,
           reviewer.id != source.roleID,
           !existing.contains(where: {
               $0.teamID == team.id && $0.roleID == reviewerID && $0.dependsOn.contains(source.id)
           }),
           !created.contains(where: {
               $0.roleID == reviewerID && $0.dependsOn.contains(source.id)
           }) {
            let artifacts = result.artifacts.prefix(6)
                .map { "\($0.name) — \($0.path)" }
                .joined(separator: "\n")
            created.append(AgentJob(
                teamID: team.id,
                title: "Review: \(source.title)",
                brief: "Review the work from \(sourceRole.name).\n\nSource summary:\n\(result.summary)\n\nArtifacts:\n\(artifacts.isEmpty ? "No files were written." : artifacts)\n\nBlocking findings first, each with a concrete acceptance check. Do not approve work you have not inspected.",
                roleID: reviewerID,
                dependsOn: [source.id],
                origin: .review
            ))
        }

        return created
    }
}
