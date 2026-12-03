import XCTest
@testable import LocalStudioCore

final class AgentFollowUpTests: XCTestCase {
    private func source(
        role: String = "concept-artist",
        reviewer: String? = nil,
        status: AgentJobStatus = .completed
    ) -> AgentJob {
        AgentJob(
            teamID: "game-studio",
            title: "Concept",
            brief: "Brief",
            roleID: role,
            status: status,
            reviewerRoleID: reviewer
        )
    }

    private func result(handoff: String? = "3d-modeler", reviewerMessage: Bool = false) -> AgentJobResult {
        AgentJobResult(
            summary: "Delivered the concept.",
            artifacts: [],
            handoffToRoleID: reviewerMessage ? nil : handoff,
            handoffMessage: reviewerMessage ? nil : "Build this in 3D."
        )
    }

    func testHandoffCreatesDependencyLinkedJob() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source()
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source],
            result: result()
        )
        XCTAssertEqual(jobs.count, 1)
        XCTAssertEqual(jobs.first?.roleID, "3d-modeler")
        XCTAssertEqual(jobs.first?.origin, .handoff)
        XCTAssertEqual(jobs.first?.dependsOn, [source.id])
        XCTAssertTrue(jobs.first?.brief.contains("Build this in 3D.") == true)
    }

    func testExistingDependentJobSuppressesDuplicateHandoff() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source()
        let planned = AgentJob(
            teamID: team.id,
            title: "Model",
            brief: "Model",
            roleID: "3d-modeler",
            dependsOn: [source.id]
        )
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source, planned],
            result: result()
        )
        XCTAssertTrue(jobs.isEmpty)
    }

    func testReviewCreatesReviewJob() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source(reviewer: "qa-critic")
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source],
            result: result(handoff: nil)
        )
        XCTAssertEqual(jobs.count, 1)
        XCTAssertEqual(jobs.first?.roleID, "qa-critic")
        XCTAssertEqual(jobs.first?.origin, .review)
        XCTAssertEqual(jobs.first?.dependsOn, [source.id])
    }

    func testSameTargetDoesNotCreateTwoJobs() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source(reviewer: "3d-modeler")
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source],
            result: result(handoff: "3d-modeler")
        )
        XCTAssertEqual(jobs.count, 1)
        XCTAssertEqual(jobs.first?.origin, .handoff)
    }

    func testDisabledTargetAndReviewerAreSkipped() {
        var team = AgentTeam.gameStudioTemplate()
        guard let modeler = team.roles.firstIndex(where: { $0.id == "3d-modeler" }),
              let critic = team.roles.firstIndex(where: { $0.id == "qa-critic" }) else {
            return XCTFail("template roles missing")
        }
        team.roles[modeler].enabled = false
        team.roles[critic].enabled = false
        let source = source(reviewer: "qa-critic")
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source],
            result: result()
        )
        XCTAssertTrue(jobs.isEmpty)
    }

    func testCompleteSourceIsRequired() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source(status: .running)
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: [source],
            result: result()
        )
        XCTAssertTrue(jobs.isEmpty)
    }

    func testFollowUpCeiling() {
        let team = AgentTeam.gameStudioTemplate()
        let source = source()
        let existing = (0..<8).map { index in
            AgentJob(
                teamID: team.id,
                title: "Existing \(index)",
                brief: "Brief",
                roleID: "gameplay-engineer",
                origin: .handoff
            )
        } + [source]
        let jobs = AgentFollowUpPlanner.makeJobs(
            source: source,
            team: team,
            existing: existing,
            result: result()
        )
        XCTAssertTrue(jobs.isEmpty)
    }
}
