import XCTest
@testable import LocalStudioCore

final class ChatTitleTests: XCTestCase {
    func testCollapsesWhitespace() {
        XCTAssertEqual(ChatTitle.make(from: "  make\n a\tgame  "), "make a game")
    }

    func testEmptyPromptFallsBack() {
        XCTAssertEqual(ChatTitle.make(from: " \n\t "), "New chat")
    }

    func testLongPromptIsTrimmedWithEllipsis() {
        let title = ChatTitle.make(from: String(repeating: "a", count: 90), limit: 20)
        XCTAssertEqual(title, String(repeating: "a", count: 20) + "…")
    }

    func testShortPromptIsUnchanged() {
        XCTAssertEqual(ChatTitle.make(from: "reference art for a platformer"), "reference art for a platformer")
    }
}
