import XCTest
@testable import LocalStudioCore

final class EventBusTests: XCTestCase {
    func testBroadcastsEveryEventToEverySubscriber() async {
        let bus = EventBus()
        let firstStream = await bus.stream()
        let secondStream = await bus.stream()
        let count = await bus.subscriberCount()
        XCTAssertEqual(count, 2)

        let first = AppEvent.engineState(EngineStateEvent(engineID: "llama.cpp", state: .starting))
        let second = AppEvent.firstToken(FirstTokenEvent(requestID: UUID(), seconds: 0.62))
        await bus.publish(first)
        await bus.publish(second)

        var firstIterator = firstStream.makeAsyncIterator()
        var secondIterator = secondStream.makeAsyncIterator()

        let firstOne = await firstIterator.next()
        let firstTwo = await firstIterator.next()
        let secondOne = await secondIterator.next()

        XCTAssertEqual(firstOne, first)
        XCTAssertEqual(firstTwo, second)
        XCTAssertEqual(secondOne, first)
    }

    func testSlowSubscriberKeepsTheNewestEvents() async {
        let bus = EventBus()
        let stream = await bus.stream(bufferingPolicy: .bufferingNewest(2))

        for index in 0..<5 {
            await bus.publish(
                .token(TokenEvent(requestID: UUID(), text: "\(index)", kind: .content, index: index))
            )
        }

        var iterator = stream.makeAsyncIterator()
        let first = await iterator.next()
        let second = await iterator.next()

        guard case .token(let firstToken)? = first, case .token(let secondToken)? = second else {
            XCTFail("expected two token events")
            return
        }
        XCTAssertEqual(firstToken.text, "3")
        XCTAssertEqual(secondToken.text, "4")
    }
}
