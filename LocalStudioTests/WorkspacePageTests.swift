import XCTest
@testable import LocalStudio

final class WorkspacePageTests: XCTestCase {
    func testNavigationStartsAtChatAndHidesDebug() {
        XCTAssertEqual(WorkspacePage.navigation.first, .chat)
        XCTAssertFalse(WorkspacePage.navigation.contains(.debug))
        XCTAssertEqual(WorkspacePage.navigation.count, 14)
    }

    func testEveryPageHasATitleAndSymbol() {
        for page in WorkspacePage.allCases {
            XCTAssertFalse(page.title.isEmpty, "missing title for \(page.rawValue)")
            XCTAssertFalse(page.systemImage.isEmpty, "missing symbol for \(page.rawValue)")
        }
    }

    func testPlaceholderPagesExplainTheirMilestone() {
        for page in WorkspacePage.allCases where page != .chat && page != .debug {
            XCTAssertFalse(page.arrivalNote.isEmpty, "missing arrival note for \(page.rawValue)")
        }
        XCTAssertTrue(WorkspacePage.models.arrivalNote.contains("catalog"))
        XCTAssertTrue(WorkspacePage.engines.arrivalNote.contains("Detection"))
        XCTAssertTrue(WorkspacePage.forge.arrivalNote.contains("Qwen 4"))
    }
}
