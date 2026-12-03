import XCTest
@testable import LocalStudioCore

final class AgentTeamTests: XCTestCase {
    func testGameStudioTemplateIsValid() throws {
        let team = AgentTeam.gameStudioTemplate()
        XCTAssertNoThrow(try team.validate())
        XCTAssertEqual(team.orchestrator?.kind, .orchestrator)
        XCTAssertEqual(team.roles.count, 8)
        XCTAssertTrue(team.roles.contains { $0.kind == .conceptArtist })
        XCTAssertTrue(team.roles.contains { $0.kind == .modeler3D })
        XCTAssertTrue(team.roles.contains { $0.kind == .engineer })
        XCTAssertTrue(team.roles.contains { $0.kind == .critic })
        XCTAssertTrue(team.roles.contains { $0.kind == .researcher })
        XCTAssertEqual(team.orchestratorRoleID, "director")
    }

    func testReportsToMustExist() {
        var team = AgentTeam.gameStudioTemplate()
        team.roles[1].reportsTo = "missing"
        XCTAssertThrowsError(try team.validate()) { error in
            XCTAssertEqual(
                error as? AgentTeamError,
                .unknownReportsTo("art-director/missing")
            )
        }
    }

    func testDisabledOrchestratorIsRejected() {
        var team = AgentTeam.gameStudioTemplate()
        guard let index = team.roles.firstIndex(where: { $0.id == team.orchestratorRoleID }) else {
            return XCTFail("missing orchestrator")
        }
        team.roles[index].enabled = false
        XCTAssertThrowsError(try team.validate()) { error in
            XCTAssertEqual(error as? AgentTeamError, .disabledOrchestrator)
        }
    }

    func testDuplicateRoleIDIsRejected() {
        var team = AgentTeam.gameStudioTemplate()
        team.roles.append(team.roles[1])
        XCTAssertThrowsError(try team.validate()) { error in
            XCTAssertEqual(error as? AgentTeamError, .duplicateRoleID("art-director"))
        }
    }

    func testEveryTemplateRoleHasAUniqueName() {
        let names = AgentTeam.gameStudioTemplate().roles.map(\.name)
        XCTAssertEqual(Set(names).count, names.count)
    }
}
