import Foundation

/// Broadcasts typed app events to any number of async subscribers.
///
/// Each subscriber gets its own bounded stream (newest 1,024 events): a paused view
/// drops stale progress instead of pinning memory. Consumers that need authoritative
/// state read it from services; the bus is for live progress.
public actor EventBus {
    public static let defaultBufferSize = 1_024

    private var continuations: [UUID: AsyncStream<AppEvent>.Continuation] = [:]

    public init() {}

    public func stream(
        bufferingPolicy: AsyncStream<AppEvent>.Continuation.BufferingPolicy = .bufferingNewest(EventBus.defaultBufferSize)
    ) -> AsyncStream<AppEvent> {
        let id = UUID()
        let pair = AsyncStream<AppEvent>.makeStream(bufferingPolicy: bufferingPolicy)
        continuations[id] = pair.continuation
        pair.continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(id) }
        }
        return pair.stream
    }

    public func publish(_ event: AppEvent) {
        for continuation in continuations.values {
            continuation.yield(event)
        }
    }

    public func subscriberCount() -> Int {
        continuations.count
    }

    private func removeSubscriber(_ id: UUID) {
        continuations[id] = nil
    }
}
