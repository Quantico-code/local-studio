import Foundation
import Observation

/// UI-facing owner of the installed text engine. Detection and process control stay
/// in the actor adapter; this class only serialises requests and exposes state.
@MainActor
@Observable
public final class EngineManager {
    public private(set) var installState: EngineInstallState = .unknown
    public private(set) var session: EngineSession?
    public private(set) var isStarting = false
    public private(set) var lastError: String?

    private let adapter: LlamaCppAdapter
    private let events: EventBus

    public init(events: EventBus, runtimeDirectory: URL, logDirectory: URL) {
        self.events = events
        self.adapter = LlamaCppAdapter(runtimeDirectory: runtimeDirectory, logDirectory: logDirectory)
    }

    public var displayName: String { adapter.displayName }
    public var capabilities: EngineCapabilities { adapter.capabilities }
    public var requirements: EngineRequirements { adapter.requirements }

    public var installation: EngineInstallation? {
        if case .found(let installation) = installState {
            return installation
        }
        return nil
    }

    public func detect() async {
        installState = .checking
        installState = await adapter.detect()
    }

    public func chooseBinary(at url: URL) async {
        await adapter.setBinary(url)
        await detect()
    }

    public func ensureSession(for model: LocalModel, contextSize: Int) async throws -> EngineSession {
        if let session, session.modelID == model.id {
            return session
        }

        if session != nil {
            await stop()
        }

        if installState.isFound == false {
            await detect()
        }
        guard installState.isFound else {
            throw EngineError.notInstalled
        }

        isStarting = true
        lastError = nil
        await events.publish(.engineState(EngineStateEvent(engineID: adapter.id.rawValue, state: .starting)))
        defer { isStarting = false }

        do {
            let config = EngineConfig(
                contextSize: contextSize,
                gpuLayers: 99,
                apiKey: UUID().uuidString
            )
            let newSession = try await adapter.start(model: model, config: config)
            session = newSession
            lastError = nil
            await events.publish(.engineState(EngineStateEvent(engineID: adapter.id.rawValue, state: .running)))
            return newSession
        } catch is CancellationError {
            // A stop or chat switch interrupted startup: the adapter has already
            // terminated the child, so this is not an engine failure.
            lastError = nil
            await events.publish(.engineState(EngineStateEvent(engineID: adapter.id.rawValue, state: .stopped)))
            throw CancellationError()
        } catch {
            lastError = error.localizedDescription
            await events.publish(
                .engineState(
                    EngineStateEvent(
                        engineID: adapter.id.rawValue,
                        state: .failed,
                        detail: error.localizedDescription
                    )
                )
            )
            throw error
        }
    }

    public func stop() async {
        guard session != nil else { return }
        await events.publish(.engineState(EngineStateEvent(engineID: adapter.id.rawValue, state: .stopping)))
        await adapter.stop()
        session = nil
        await events.publish(.engineState(EngineStateEvent(engineID: adapter.id.rawValue, state: .stopped)))
    }

    public func logTail(maxLines: Int = 20) async -> [String] {
        await adapter.logTail(maxLines: maxLines)
    }
}
