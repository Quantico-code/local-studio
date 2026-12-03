import Foundation

/// A model file the app can hand to an engine. It is a file reference, not a copy:
/// large GGUF files stay where the user keeps them.
public struct LocalModel: Codable, Identifiable, Sendable, Equatable {
    public var id: String
    public var displayName: String
    public var path: URL
    public var format: String
    public var sizeBytes: UInt64
    public var contextWindow: Int

    public init(
        id: String,
        displayName: String,
        path: URL,
        format: String,
        sizeBytes: UInt64,
        contextWindow: Int
    ) {
        self.id = id
        self.displayName = displayName
        self.path = path
        self.format = format
        self.sizeBytes = sizeBytes
        self.contextWindow = contextWindow
    }

    public var displaySize: String { ByteFormatting.string(bytes: sizeBytes) }

    public var fileExists: Bool {
        FileManager.default.fileExists(atPath: path.path)
    }
}
