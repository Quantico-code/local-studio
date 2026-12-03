import Foundation

/// Pure scheduling rules, kept separate from process supervision so they can be
/// tested without an engine. A job is runnable only when every dependency has
/// completed and the team/role concurrency ceilings are respected.
public enum AgentScheduler {
    public enum DependencyState: String, Sendable, Equatable {
        case ready
        case waiting
        case blocked
    }

    public static func dependencyState(for job: AgentJob, in jobs: [AgentJob]) -> DependencyState {
        guard !job.dependsOn.isEmpty else { return .ready }
        let byID = Dictionary(uniqueKeysWithValues: jobs.map { ($0.id, $0) })
        var waiting = false
        for dependencyID in job.dependsOn {
            guard let dependency = byID[dependencyID] else {
                return .blocked
            }
            switch dependency.status {
            case .completed:
                continue
            case .failed, .cancelled, .blocked:
                return .blocked
            case .queued, .running:
                waiting = true
            }
        }
        return waiting ? .waiting : .ready
    }

    public static func nextRunnable(
        in jobs: [AgentJob],
        maxConcurrent: Int,
        activeRoleCounts: [String: Int],
        roleLimits: [String: Int]
    ) -> AgentJob? {
        guard activeRoleCounts.values.reduce(0, +) < max(1, maxConcurrent) else {
            return nil
        }

        return jobs
            .filter { $0.status == .queued }
            .filter { dependencyState(for: $0, in: jobs) == .ready }
            .filter { job in
                let active = activeRoleCounts[job.roleID] ?? 0
                let limit = max(1, roleLimits[job.roleID] ?? 1)
                return active < limit
            }
            .sorted { lhs, rhs in
                if lhs.priority != rhs.priority { return lhs.priority > rhs.priority }
                if lhs.createdAt != rhs.createdAt { return lhs.createdAt < rhs.createdAt }
                return lhs.id.uuidString < rhs.id.uuidString
            }
            .first
    }

    /// Recomputes blocked/queued state from the dependency graph. A job whose
    /// dependency was retried and is now queued again becomes queued too, so an
    /// ordinary failure does not strand the rest of the plan. Returns changed IDs.
    @discardableResult
    public static func markBlocked(_ jobs: inout [AgentJob]) -> [UUID] {
        var blocked: [UUID] = []
        var changed = true
        while changed {
            changed = false
            for index in jobs.indices where jobs[index].status == .queued || jobs[index].status == .blocked {
                if dependencyState(for: jobs[index], in: jobs) == .blocked {
                    if jobs[index].status == .queued {
                        jobs[index].status = .blocked
                        blocked.append(jobs[index].id)
                        changed = true
                    }
                } else if jobs[index].status == .blocked {
                    jobs[index].status = .queued
                    blocked.append(jobs[index].id)
                    changed = true
                }
            }
        }
        return blocked
    }
}
