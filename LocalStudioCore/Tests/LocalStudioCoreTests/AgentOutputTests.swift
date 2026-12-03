import XCTest
@testable import LocalStudioCore

final class AgentOutputTests: XCTestCase {
    func testParsesFencedJSON() throws {
        let text = """
        Here is the deliverable:
        ```json
        {"summary":"Wrote a player controller.","artifacts":[{"name":"player.gd","kind":"code","content":"extends CharacterBody2D"}],"notes":"Run in Godot 4."}
        ```
        """
        let output = try XCTUnwrap(AgentOutputParser.parse(text))
        XCTAssertEqual(output.summary, "Wrote a player controller.")
        XCTAssertEqual(output.artifacts?.count, 1)
        XCTAssertEqual(output.artifacts?.first?.name, "player.gd")
        XCTAssertEqual(output.notes, "Run in Godot 4.")
    }

    func testParsesBareJSONWithProseAroundIt() {
        let text = "Result: {\"summary\":\"Spec shipped.\",\"artifacts\":[]} done"
        XCTAssertEqual(AgentOutputParser.parse(text)?.summary, "Spec shipped.")
    }

    func testRejectsProseOnly() {
        XCTAssertNil(AgentOutputParser.parse("I made a model."))
    }

    func testArtifactKindFallbacks() {
        XCTAssertEqual(AgentArtifactKind.from("markdown"), .text)
        XCTAssertEqual(AgentArtifactKind.from("glb"), .mesh)
        XCTAssertEqual(AgentArtifactKind.from("unknown-kind"), .other)
    }

    func testPlanValidatorRejectsCycle() {
        let team = AgentTeam.gameStudioTemplate()
        let plan = AgentPlan(
            summary: "Plan",
            jobs: [
                AgentPlanJob(title: "A", brief: "A", roleID: "gameplay-engineer", dependsOn: [1]),
                AgentPlanJob(title: "B", brief: "B", roleID: "gameplay-engineer", dependsOn: [0])
            ]
        )
        XCTAssertThrowsError(try AgentPlanValidator.validate(plan, roles: team.roles)) { error in
            XCTAssertEqual(error as? AgentPlanValidationError, .cycle)
        }
    }

    func testPlanValidatorRejectsUnknownRole() {
        let team = AgentTeam.gameStudioTemplate()
        let plan = AgentPlan(
            summary: "Plan",
            jobs: [AgentPlanJob(title: "A", brief: "A", roleID: "not-a-role")]
        )
        XCTAssertThrowsError(try AgentPlanValidator.validate(plan, roles: team.roles)) { error in
            XCTAssertEqual(error as? AgentPlanValidationError, .unknownRole("not-a-role"))
        }
    }

    func testPlanValidatorRejectsDisabledRole() {
        var team = AgentTeam.gameStudioTemplate()
        guard let index = team.roles.firstIndex(where: { $0.id == "3d-modeler" }) else {
            return XCTFail("missing 3d role")
        }
        team.roles[index].enabled = false
        let plan = AgentPlan(
            summary: "Plan",
            jobs: [AgentPlanJob(title: "Model", brief: "Model", roleID: "3d-modeler")]
        )
        XCTAssertThrowsError(try AgentPlanValidator.validate(plan, roles: team.roles)) { error in
            XCTAssertEqual(error as? AgentPlanValidationError, .disabledRole("3d-modeler"))
        }
    }

    func testPlanValidatorAcceptsDiamond() throws {
        let team = AgentTeam.gameStudioTemplate()
        let plan = AgentPlan(
            summary: "Plan",
            jobs: [
                AgentPlanJob(title: "Concept", brief: "Concept", roleID: "concept-artist"),
                AgentPlanJob(title: "Model", brief: "Model", roleID: "3d-modeler", dependsOn: [0]),
                AgentPlanJob(title: "Code", brief: "Code", roleID: "gameplay-engineer", dependsOn: [0]),
                AgentPlanJob(title: "Review", brief: "Review", roleID: "qa-critic", dependsOn: [1, 2])
            ]
        )
        XCTAssertNoThrow(try AgentPlanValidator.validate(plan, roles: team.roles))
    }
}
