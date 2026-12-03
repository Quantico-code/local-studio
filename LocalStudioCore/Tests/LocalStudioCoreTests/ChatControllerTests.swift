import Foundation
import XCTest
@testable import LocalStudioCore

@MainActor
final class ChatControllerTests: XCTestCase {
    func testStopBeforeFirstTokenKeepsPromptAndDropsPlaceholder() async throws {
        let persistence = FakeChatPersistence()
        let streamer = FakeChatStreamer()
        let controller = makeChatController(persistence: persistence, streamer: streamer)

        controller.draft = "write a haiku"
        controller.send()

        let started = await waitUntil { streamer.requestCount == 1 }
        XCTAssertTrue(started, "the request never reached the stream")
        XCTAssertEqual(controller.messages.count, 2)

        controller.stop()
        streamer.finish()
        await controller.flush()

        let chat = try XCTUnwrap(persistence.chats.first)
        XCTAssertEqual(chat.title, "write a haiku")
        let stored = persistence.messages(in: chat.id)
        XCTAssertEqual(stored.map(\.role), [.user])
        XCTAssertEqual(stored.first?.content, "write a haiku")
        XCTAssertEqual(controller.messages.map(\.role), [.user])
        XCTAssertEqual(persistence.deletedMessageIDs.count, 1)
        XCTAssertEqual(persistence.currentChatID, chat.id)
        XCTAssertFalse(controller.isStreaming)
        XCTAssertFalse(controller.isSaving)
    }

    func testFinalReplyAndStoppedPartialSurviveFlush() async throws {
        let persistence = FakeChatPersistence()
        let usage = UsageEvent(
            requestID: UUID(),
            promptTokens: 4,
            completionTokens: 2,
            generationSeconds: 1
        )
        let streamer = FakeChatStreamer(script: [
            .content("Hello "),
            .content("there"),
            .usage(usage)
        ])
        let controller = makeChatController(persistence: persistence, streamer: streamer)

        controller.draft = "hello"
        controller.send()

        let streamed = await waitUntil {
            controller.messages.last?.content == "Hello there"
                && controller.lastUsage?.completionTokens == 2
        }
        XCTAssertTrue(streamed, "the scripted reply never arrived")
        streamer.finish()
        let saved = await waitUntil { !controller.isSaving }
        XCTAssertTrue(saved, "the request never finished saving")

        await controller.flush()

        let chat = try XCTUnwrap(persistence.chats.first)
        let stored = persistence.messages(in: chat.id)
        XCTAssertEqual(stored.map(\.role), [.user, .assistant])
        XCTAssertEqual(stored.last?.content, "Hello there")
        XCTAssertEqual(stored.last?.usage?.completionTokens, 2)
        XCTAssertEqual(stored.last?.usage?.promptTokens, 4)
        XCTAssertEqual(controller.messages.last?.usage?.completionTokens, 2)
        XCTAssertFalse(controller.isStreaming)

        // A stopped partial is written by `newChat` without waiting for the stream
        // task, and the later flush must not delete it.
        let partialPersistence = FakeChatPersistence()
        let partialStreamer = FakeChatStreamer(script: [.content("Half a th")])
        let partialController = makeChatController(
            persistence: partialPersistence,
            streamer: partialStreamer
        )
        partialController.draft = "start"
        partialController.send()
        let tokenArrived = await waitUntil {
            partialController.messages.last?.content == "Half a th"
        }
        XCTAssertTrue(tokenArrived, "the partial token never arrived")

        partialController.stop()
        await partialController.newChat()
        partialStreamer.finish()
        await partialController.flush()

        let partialChat = try XCTUnwrap(partialPersistence.chats.first)
        let partialMessages = partialPersistence.messages(in: partialChat.id)
        XCTAssertEqual(partialMessages.map(\.role), [.user, .assistant])
        XCTAssertEqual(partialMessages.last?.content, "Half a th")
        XCTAssertTrue(partialController.messages.isEmpty)
    }

    func testStopDuringFirstSaveKeepsPrompt() async throws {
        let persistence = FakeChatPersistence()
        let streamer = FakeChatStreamer()
        let controller = makeChatController(persistence: persistence, streamer: streamer)
        persistence.holdsBeginChat = true

        controller.draft = "quick question"
        controller.send()
        let blocked = await waitUntil { persistence.beginGate.waitingCount == 1 }
        XCTAssertTrue(blocked, "the first save never blocked")

        controller.stop()
        persistence.beginGate.open()
        let saved = await waitUntil { !controller.isSaving }
        XCTAssertTrue(saved, "the stopped first save never settled")

        let chat = try XCTUnwrap(persistence.chats.first)
        XCTAssertEqual(chat.title, "quick question")
        XCTAssertEqual(persistence.messages(in: chat.id).map(\.role), [.user])
        XCTAssertEqual(persistence.messages(in: chat.id).map(\.content), ["quick question"])
        XCTAssertEqual(controller.messages.map(\.role), [.user])
        XCTAssertEqual(persistence.deletedMessageIDs.count, 1)
        XCTAssertEqual(streamer.requestCount, 0)
    }

    func testEngineFailureClearsPlaceholderAndShowsError() async throws {
        let persistence = FakeChatPersistence()
        let engine = FakeChatEngine()
        engine.failure = TestFailure()
        let controller = makeChatController(
            persistence: persistence,
            streamer: FakeChatStreamer(),
            engine: engine
        )

        controller.draft = "boom"
        controller.send()
        let settled = await waitUntil { !controller.isSaving }
        XCTAssertTrue(settled, "the failed request never settled")

        XCTAssertEqual(controller.phase.rawValue, "error")
        XCTAssertTrue(controller.error != nil)
        XCTAssertEqual(controller.messages.map(\.role), [.user])
        let chat = try XCTUnwrap(persistence.chats.first)
        XCTAssertEqual(persistence.messages(in: chat.id).map(\.role), [.user])
        XCTAssertEqual(persistence.messages(in: chat.id).map(\.content), ["boom"])
        XCTAssertEqual(persistence.deletedMessageIDs.count, 1)
    }

    func testFlushWritesBeforeWaitingOnAStuckEngine() async throws {
        let persistence = FakeChatPersistence()
        let streamer = FakeChatStreamer()
        let engine = FakeChatEngine()
        let controller = makeChatController(
            persistence: persistence,
            streamer: streamer,
            engine: engine
        )

        engine.holdsSession = true
        controller.draft = "stuck request"
        controller.send()
        let blocked = await waitUntil { engine.sessionGate.waitingCount == 1 }
        XCTAssertTrue(blocked, "the engine session never blocked")

        controller.stop()
        let flushing = Task { await controller.flush() }
        let wrote = await waitUntil { persistence.messages.count == 1 }
        XCTAssertTrue(wrote, "flush waited for the stuck engine before writing")
        XCTAssertEqual(persistence.messages.map(\.role), [.user])

        engine.sessionGate.open()
        let streamStarted = await waitUntil { streamer.requestCount == 1 }
        XCTAssertTrue(streamStarted, "the cancelled request never reached the stream")
        streamer.finish()
        await flushing.value
        XCTAssertFalse(controller.isSaving)
        XCTAssertEqual(persistence.messages.map(\.content), ["stuck request"])
    }

    func testOpeningAChatWaitsForTheFinalWrite() async throws {
        let persistence = FakeChatPersistence()
        let streamer = FakeChatStreamer(script: [.content("Final")])
        let controller = makeChatController(persistence: persistence, streamer: streamer)

        controller.draft = "hello"
        controller.send()
        let streamed = await waitUntil { controller.messages.last?.content == "Final" }
        XCTAssertTrue(streamed, "the reply never streamed")
        let createdChat = controller.currentChatID
        XCTAssertTrue(createdChat != nil, "the chat was never created")
        guard let chatID = createdChat else { return }

        persistence.holdsUpdate = true
        streamer.finish()
        let blocked = await waitUntil { persistence.updateGate.waitingCount == 1 }
        XCTAssertTrue(blocked, "the final write never blocked")
        XCTAssertEqual(controller.phase.rawValue, "done")

        let opening = Task { await controller.openChat(id: chatID) }
        // Give openChat time to reach the blocked write. Without that wait it would
        // reload at once; with it, the reload is parked behind the write.
        try await Task.sleep(nanoseconds: 100_000_000)
        XCTAssertEqual(persistence.loadCount, 0, "openChat loaded before the final write landed")
        persistence.updateGate.open()
        await opening.value

        // Without waiting for the in-flight write, the reload would filter out the
        // still-empty placeholder and return only the user turn.
        XCTAssertEqual(controller.messages.map(\.content), ["hello", "Final"])
        XCTAssertEqual(persistence.messages(in: chatID).map(\.content), ["hello", "Final"])
    }

    func testStopThenSendKeepsTheStoppedPartial() async throws {
        let persistence = FakeChatPersistence()
        persistence.honorsCancellation = true
        let streamer = FakeChatStreamer(script: [.content("partial")])
        let controller = makeChatController(persistence: persistence, streamer: streamer)

        controller.draft = "first"
        controller.send()
        let streamed = await waitUntil { controller.messages.last?.content == "partial" }
        XCTAssertTrue(streamed, "the first reply never streamed")
        let createdChat = controller.currentChatID
        XCTAssertTrue(createdChat != nil, "the chat was never created")
        guard let chatID = createdChat else { return }

        controller.stop()
        let saved = await waitUntil {
            persistence.messages(in: chatID).first { $0.role == .assistant }?.content == "partial"
        }
        XCTAssertTrue(saved, "the stop drain did not persist the partial")
        XCTAssertEqual(persistence.cancelledWriteCount, 0, "a write ran on the cancelled request task")

        controller.draft = "second"
        controller.send()
        try await Task.sleep(nanoseconds: 50_000_000)
        XCTAssertEqual(
            persistence.messages(in: chatID).first { $0.role == .assistant }?.content,
            "partial",
            "the second request clobbered the stored partial"
        )
        await controller.flush()
    }

    func testRapidChatSwitchingKeepsTheLastClickAndSavesThePartial() async throws {
        let persistence = FakeChatPersistence()
        persistence.seedChat(id: "a", title: "Alpha")
        persistence.seedMessage(id: "a1", chatID: "a", role: .user, content: "hello")
        persistence.seedMessage(id: "a2", chatID: "a", role: .assistant, content: "hi")
        persistence.seedChat(id: "b", title: "Beta")
        persistence.seedMessage(id: "b1", chatID: "b", role: .user, content: "beta question")

        let streamer = FakeChatStreamer(script: [.content("Part")])
        let controller = makeChatController(persistence: persistence, streamer: streamer)

        await controller.openChat(id: "a")
        XCTAssertEqual(controller.messages.map(\.content), ["hello", "hi"])

        controller.draft = "draft for a"
        controller.send()
        let streamed = await waitUntil { controller.messages.last?.content == "Part" }
        XCTAssertTrue(streamed, "the scripted partial never arrived")

        persistence.holdsLoadChat = true
        let toBeta = Task { await controller.openChat(id: "b") }
        let betaWaiting = await waitUntil { persistence.loadGate.waitingCount == 1 }
        XCTAssertTrue(betaWaiting, "the Beta load never started")

        let backToAlpha = Task { await controller.openChat(id: "a") }
        let alphaWaiting = await waitUntil { persistence.loadGate.waitingCount == 2 }
        XCTAssertTrue(alphaWaiting, "the Alpha load never started")

        persistence.loadGate.open()
        await toBeta.value
        await backToAlpha.value
        streamer.finish()
        await controller.flush()

        XCTAssertEqual(controller.currentChatID, "a")
        XCTAssertEqual(persistence.currentChatID, "a")
        XCTAssertEqual(
            controller.messages.map(\.content),
            ["hello", "hi", "draft for a", "Part"]
        )
        XCTAssertEqual(
            persistence.messages(in: "a").map(\.content),
            ["hello", "hi", "draft for a", "Part"]
        )
    }
}
