import Foundation
import LocalStudioCore
import Observation

/// Samples the app's own footprint while a view is visible. Owning this in an
/// observable model keeps the sampling loop off the view's identity and makes the
/// lifecycle explicit: the loop lives exactly as long as the `.task` that runs it.
@MainActor
@Observable
final class AppMemorySampler {
    private(set) var footprintBytes: UInt64 = 0
    @ObservationIgnored private var isRunning = false

    func run(interval: Duration = .milliseconds(500)) async {
        guard !isRunning else { return }
        isRunning = true
        defer { isRunning = false }

        while !Task.isCancelled {
            footprintBytes = AppMemoryProbe.footprintBytes()
            try? await Task.sleep(for: interval)
        }
    }
}
