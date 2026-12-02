import Foundation
import Observation

/// Samples the app's own footprint while at least one visible view is holding a
/// sampling task. The last view to leave stops the loop, so the app never samples in
/// the background. One instance lives in `AppEnvironment`, so the Inspector and the
/// Debug page cannot disagree.
@MainActor
@Observable
public final class AppMemorySampler {
    public private(set) var footprintBytes: UInt64 = 0

    @ObservationIgnored private var users = 0
    @ObservationIgnored private var loop: Task<Void, Never>?

    public init() {}

    /// Call from a view's `.task`. The loop runs while any caller is alive; cancellation
    /// of the last caller stops it.
    public func run(interval: Duration = .milliseconds(500)) async {
        users += 1
        startLoopIfNeeded(interval: interval)

        defer {
            users -= 1
            if users == 0 {
                loop?.cancel()
                loop = nil
            }
        }

        while !Task.isCancelled {
            try? await Task.sleep(for: interval)
        }
    }

    private func startLoopIfNeeded(interval: Duration) {
        guard loop == nil else { return }
        loop = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                self?.footprintBytes = AppMemoryProbe.footprintBytes()
                try? await Task.sleep(for: interval)
            }
        }
    }
}
