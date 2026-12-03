import Foundation

/// Wraps the OpenAI-compatible stream with typed app events. The UI consumes the
/// returned deltas; the Inspector and logs consume the same events, so a token cannot
/// appear in one surface and not the other.
public actor GenerationService {
    private let events: EventBus

    public init(events: EventBus) {
        self.events = events
    }

    public func stream(
        session: EngineSession,
        modelID: String,
        messages: [ChatTurn],
        options: GenerationOptions,
        requestID: UUID
    ) -> AsyncThrowingStream<GenerationDelta, Error> {
        let client = OpenAIClient(baseURL: session.baseURL, apiKey: session.apiKey)
        let inner = client.stream(
            requestID: requestID,
            model: modelID,
            messages: messages,
            options: options
        )

        let events = self.events
        return AsyncThrowingStream { continuation in
            let task = Task {
                var tokenIndex = 0
                do {
                    for try await delta in inner {
                        try Task.checkCancellation()
                        switch delta {
                        case .content(let text):
                            await events.publish(
                                .token(
                                    TokenEvent(
                                        requestID: requestID,
                                        text: text,
                                        kind: .content,
                                        index: tokenIndex
                                    )
                                )
                            )
                            tokenIndex += 1
                        case .reasoning(let text):
                            await events.publish(
                                .token(
                                    TokenEvent(
                                        requestID: requestID,
                                        text: text,
                                        kind: .reasoning,
                                        index: tokenIndex
                                    )
                                )
                            )
                            tokenIndex += 1
                        case .usage(let usage):
                            await events.publish(.usage(usage))
                        case .finished:
                            break
                        }
                        continuation.yield(delta)
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: CancellationError())
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
