import Foundation
import Observation
import os

/// The user's imported GGUF files. Paths are persisted in a small JSON index; files
/// are never copied, so importing a 40 GB model is instant and does not double disk
/// use. A missing file stays listed with an explicit missing state rather than being
/// silently forgotten.
@MainActor
@Observable
public final class ModelLibrary {
    public private(set) var models: [LocalModel] = []
    public private(set) var lastError: String?
    public let modelsDirectory: URL
    private let indexURL: URL
    private let logger = Logger(subsystem: AppIdentity.bundleIdentifier, category: "models")

    public init(modelsDirectory: URL, indexURL: URL) {
        self.modelsDirectory = modelsDirectory
        self.indexURL = indexURL
    }

    public func load() {
        loadIndex()
        scanModelsDirectory()
    }

    public func scanModelsDirectory() {
        let fileManager = FileManager.default
        guard let entries = try? fileManager.contentsOfDirectory(
            at: modelsDirectory,
            includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else {
            return
        }

        var known = Dictionary(uniqueKeysWithValues: models.map { ($0.id, $0) })
        for url in entries where url.pathExtension.lowercased() == "gguf" {
            let id = Self.identifier(for: url)
            if let existing = known[id] {
                known[id] = existing
                continue
            }
            if let model = makeModel(at: url) {
                known[id] = model
            }
        }
        models = known.values.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        saveIndex()
    }

    @discardableResult
    public func add(url: URL) -> LocalModel? {
        guard url.pathExtension.lowercased() == "gguf" else {
            lastError = "Only .gguf files can be added in this milestone."
            return nil
        }
        guard FileManager.default.fileExists(atPath: url.path) else {
            lastError = "That file no longer exists."
            return nil
        }
        guard let model = makeModel(at: url) else {
            lastError = "The file could not be read."
            return nil
        }
        if let index = models.firstIndex(where: { $0.id == model.id }) {
            models[index] = model
        } else {
            models.append(model)
        }
        models.sort { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
        lastError = nil
        saveIndex()
        return model
    }

    public func remove(id: String) {
        models.removeAll { $0.id == id }
        saveIndex()
    }

    public func model(id: String?) -> LocalModel? {
        guard let id else { return nil }
        return models.first { $0.id == id }
    }

    private func makeModel(at url: URL) -> LocalModel? {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        guard values?.isRegularFile == true else { return nil }
        let bytes = UInt64(values?.fileSize ?? 0)
        let name = url.deletingPathExtension().lastPathComponent
        return LocalModel(
            id: Self.identifier(for: url),
            displayName: name,
            path: url,
            format: "gguf",
            sizeBytes: bytes,
            contextWindow: 8_192
        )
    }

    private static func identifier(for url: URL) -> String {
        url.standardizedFileURL.path
    }

    private func loadIndex() {
        guard let data = try? Data(contentsOf: indexURL) else { return }
        do {
            models = try JSONDecoder.studio.decode([LocalModel].self, from: data)
        } catch {
            logger.error("Model library unreadable: \(error.localizedDescription, privacy: .public)")
            lastError = "The model library index could not be read."
            models = []
        }
    }

    private func saveIndex() {
        do {
            try FileManager.default.createDirectory(
                at: indexURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let data = try JSONEncoder.studio.encode(models)
            try data.write(to: indexURL, options: .atomic)
            lastError = nil
        } catch {
            lastError = error.localizedDescription
            logger.error("Failed to save model library: \(error.localizedDescription, privacy: .public)")
        }
    }
}
