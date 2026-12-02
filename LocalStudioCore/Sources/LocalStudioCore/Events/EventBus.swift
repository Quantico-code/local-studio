import Foundation

/// Broadcasts typed app events to any number of async subscribers.
///
/// Each subscriber gets its own bounded stream (newest 1,024 events): a paused view
/// drops stale progress instead of pinning memory. Consumers that need authoritative
/// state read it from services; the bus is for live progress.
public actor EventBus {
    public static let defaultBufferSize = 1_024
    public static let replayCapacity = 200

    private var continuations: [UUID: AsyncStream<AppEvent>.Continuation] = [:]
    private var recent: [AppEvent] = []

    public init() {}

    /// Creates a subscriber stream. `replaying` optionally yields the most recent
    /// events first, so a page opened after launch (the Debug page) can show the
    /// launch scan without the bus needing a second source of truth.
    public func stream(
        replaying: Int = 0,
        bufferingPolicy: AsyncStream<AppEvent>.Continuation.BufferingPolicy = .bufferingNewest(EventBus.defaultBufferSize)
    ) -> AsyncStream<AppEvent> {
        let id = UUID()
        let pair = AsyncStream<AppEvent>.makeStream(bufferingPolicy: bufferingPolicy)
        continuations[id] = pair.continuation
        if replaying > 0 {
            for event in recent.suffix(replaying) {
                pair.continuation.yield(event)
            }
        }
        pair.continuation.onTermination = { [weak self] _ in
            Task { await self?.removeSubscriber(id) }
        }
        return pair.stream
    }

    public func publish(_ event: AppEvent) {
        recent.append(event)
        if recent.count > Self.replayCapacity {
            recent.removeFirst(recent.count - Self.replayCapacity)
        }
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
