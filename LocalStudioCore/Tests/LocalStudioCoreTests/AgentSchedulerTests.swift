import XCTest
@testable import LocalStudioCore

final class AgentSchedulerTests: XCTestCase {
    private func job(
        id: UUID = UUID(),
        role: String = "engineer",
        status: AgentJobStatus = .queued,
        dependsOn: [UUID] = [],
        priority: Int = 0
    ) -> AgentJob {
        AgentJob(
            id: id,
            teamID: "team",
            title: "Job",
            brief: "Brief",
            roleID: role,
            status: status,
            priority: priority,
            dependsOn: dependsOn
        )
    }

    func testDependencyWaitsUntilCompleted() {
        let first = job(status: .queued)
        let second = job(dependsOn: [first.id])
        XCTAssertEqual(AgentScheduler.dependencyState(for: second, in: [first, second]), .waiting)

        var completed = first
        completed.status = .completed
        XCTAssertEqual(AgentScheduler.dependencyState(for: second, in: [completed, second]), .ready)
    }

    func testFailedDependencyBlocks() {
        var first = job()
        first.status = .failed
        let second = job(dependsOn: [first.id])
        XCTAssertEqual(AgentScheduler.dependencyState(for: second, in: [first, second]), .blocked)
    }

    func testMarkBlockedPropagates() {
        var first = job()
        first.status = .failed
        let second = job(dependsOn: [first.id])
        let third = job(dependsOn: [second.id])
        var jobs = [first, second, third]
        let changed = AgentScheduler.markBlocked(&jobs)
        XCTAssertEqual(Set(changed), Set([second.id, third.id]))
        XCTAssertEqual(jobs[1].status, .blocked)
        XCTAssertEqual(jobs[2].status, .blocked)
    }

    func testRetryingDependencyUnblocksDependents() {
        var first = job()
        first.status = .failed
        var second = job(dependsOn: [first.id])
        second.status = .blocked
        var third = job(dependsOn: [second.id])
        third.status = .blocked
        var jobs = [first, second, third]

        jobs[0].status = .queued
        AgentScheduler.markBlocked(&jobs)
        XCTAssertEqual(jobs[1].status, .queued)
        XCTAssertEqual(jobs[2].status, .queued)

        jobs[0].status = .completed
        AgentScheduler.markBlocked(&jobs)
        let next = AgentScheduler.nextRunnable(
            in: jobs,
            maxConcurrent: 4,
            activeRoleCounts: [:],
            roleLimits: ["engineer": 2]
        )
        XCTAssertEqual(next?.id, second.id)
    }

    func testConcurrencyCeiling() {
        let first = job(priority: 2)
        let second = job(priority: 1)
        let next = AgentScheduler.nextRunnable(
            in: [first, second],
            maxConcurrent: 1,
            activeRoleCounts: ["engineer": 1],
            roleLimits: ["engineer": 2]
        )
        XCTAssertNil(next)
    }

    func testPerRoleLimit() {
        let first = job()
        let second = job()
        let next = AgentScheduler.nextRunnable(
            in: [first, second],
            maxConcurrent: 4,
            activeRoleCounts: ["engineer": 1],
            roleLimits: ["engineer": 1]
        )
        XCTAssertNil(next)
    }

    func testHighestPriorityRunnableWins() {
        let low = job(priority: 0)
        let high = job(priority: 5)
        let next = AgentScheduler.nextRunnable(
            in: [low, high],
            maxConcurrent: 4,
            activeRoleCounts: [:],
            roleLimits: ["engineer": 2]
        )
        XCTAssertEqual(next?.id, high.id)
    }
}
