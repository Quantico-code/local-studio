import Foundation
import Observation

/// Holds one llama-server session per model so different roles can use different
/// local models at the same time. The pool is deliberately separate from the chat
/// engine: an agent run must not evict the model the user is chatting with.
@MainActor
@Observable
public final class AgentEnginePool {
    public private(set) var activeModelIDs: [String] = []
    public private(set) var lastError: String?

    private struct Entry {
        let adapter: LlamaCppAdapter
        let session: EngineSession
    }

    private var entries: [String: Entry] = [:]
    private let runtimeDirectory: URL
    private let logDirectory: URL

    public init(runtimeDirectory: URL, logDirectory: URL) {
        self.runtimeDirectory = runtimeDirectory
        self.logDirectory = logDirectory
    }

    public func session(
        for model: LocalModel,
        binaryURL: URL?,
        contextSize: Int,
        parallelSlots: Int = 1
    ) async throws -> EngineSession {
        if let entry = entries[model.id] {
            return entry.session
        }

        let adapter = LlamaCppAdapter(runtimeDirectory: runtimeDirectory, logDirectory: logDirectory)
        if let binaryURL {
            await adapter.setBinary(binaryURL)
        }
        // Keep at least 8K of context per slot. An 8K model therefore runs one
        // request at a time even if the team ceiling is higher; a 32K+ model can
        // use up to four parallel slots.
        let contextSlots = max(1, contextSize / 8_192)
        let slots = min(8, max(1, min(parallelSlots, contextSlots)))
        let config = EngineConfig(
            contextSize: max(2_048, contextSize),
            gpuLayers: 99,
            extraArguments: slots > 1 ? ["--parallel", "\(slots)"] : [],
            apiKey: UUID().uuidString
        )
        do {
            let session = try await adapter.start(model: model, config: config)
            entries[model.id] = Entry(adapter: adapter, session: session)
            activeModelIDs = entries.keys.sorted()
            lastError = nil
            return session
        } catch {
            lastError = error.localizedDescription
            throw error
        }
    }

    public func stopAll() async {
        let current = entries
        entries.removeAll()
        activeModelIDs = []
        for entry in current.values {
            await entry.adapter.stop()
        }
    }

    public var activeModelCount: Int { entries.count }
}
