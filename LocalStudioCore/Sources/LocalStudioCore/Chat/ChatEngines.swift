import Foundation

/// The slice of the engine manager a chat request needs. Narrow on purpose: tests
/// answer a session without starting llama-server or touching the filesystem.
@MainActor
public protocol ChatEngineProviding: AnyObject {
    func ensureSession(for model: LocalModel, contextSize: Int) async throws -> EngineSession
}

/// The slice of generation a chat request needs. It stays main-actor isolated so a
/// test double can script deltas deterministically; production hops to
/// `GenerationService` through `EngineStreamer`.
@MainActor
public protocol ChatStreaming {
    func stream(
        session: EngineSession,
        modelID: String,
        messages: [ChatTurn],
        options: GenerationOptions,
        requestID: UUID
    ) async -> AsyncThrowingStream<GenerationDelta, Error>
}

/// The slice of the model library a chat request needs.
@MainActor
public protocol ChatModelProviding: AnyObject {
    var models: [LocalModel] { get }
    func model(id: String?) -> LocalModel?
}

extension EngineManager: ChatEngineProviding {}
extension ModelLibrary: ChatModelProviding {}

/// Bridges the generation actor to the main-actor `ChatStreaming` seam.
@MainActor
public struct EngineStreamer: ChatStreaming {
    private let service: GenerationService

    public init(service: GenerationService) {
        self.service = service
    }

    public func stream(
        session: EngineSession,
        modelID: String,
        messages: [ChatTurn],
        options: GenerationOptions,
        requestID: UUID
    ) async -> AsyncThrowingStream<GenerationDelta, Error> {
        await service.stream(
            session: session,
            modelID: modelID,
            messages: messages,
            options: options,
            requestID: requestID
        )
    }
}
