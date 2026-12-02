import Foundation

// MARK: - Engine and model lifecycle

public enum EngineRunState: String, Codable, Sendable, CaseIterable {
    case stopped
    case installing
    case starting
    case running
    case stopping
    case failed
}

public struct EngineStateEvent: Sendable, Equatable {
    public var engineID: String
    public var state: EngineRunState
    public var detail: String?

    public init(engineID: String, state: EngineRunState, detail: String? = nil) {
        self.engineID = engineID
        self.state = state
        self.detail = detail
    }
}

public struct DownloadProgressEvent: Sendable, Equatable {
    public var downloadID: String
    public var displayName: String
    public var bytesReceived: UInt64
    public var bytesTotal: UInt64?
    public var bytesPerSecond: Double?

    public init(
        downloadID: String,
        displayName: String,
        bytesReceived: UInt64,
        bytesTotal: UInt64? = nil,
        bytesPerSecond: Double? = nil
    ) {
        self.downloadID = downloadID
        self.displayName = displayName
        self.bytesReceived = bytesReceived
        self.bytesTotal = bytesTotal
        self.bytesPerSecond = bytesPerSecond
    }
}

public struct ModelLoadProgressEvent: Sendable, Equatable {
    public var modelID: String
    public var fraction: Double?
    public var bytesLoaded: UInt64?
    public var bytesTotal: UInt64?

    public init(modelID: String, fraction: Double? = nil, bytesLoaded: UInt64? = nil, bytesTotal: UInt64? = nil) {
        self.modelID = modelID
        self.fraction = fraction
        self.bytesLoaded = bytesLoaded
        self.bytesTotal = bytesTotal
    }
}

// MARK: - A single request

public struct PromptProgressEvent: Sendable, Equatable {
    public var requestID: UUID
    public var processedTokens: Int
    public var totalTokens: Int?

    public init(requestID: UUID, processedTokens: Int, totalTokens: Int? = nil) {
        self.requestID = requestID
        self.processedTokens = processedTokens
        self.totalTokens = totalTokens
    }
}

public struct FirstTokenEvent: Sendable, Equatable {
    public var requestID: UUID
    public var seconds: Double

    public init(requestID: UUID, seconds: Double) {
        self.requestID = requestID
        self.seconds = seconds
    }
}

public enum TokenKind: String, Codable, Sendable {
    case content
    case reasoning
}

public struct TokenEvent: Sendable, Equatable {
    public var requestID: UUID
    public var text: String
    public var kind: TokenKind
    public var index: Int

    public init(requestID: UUID, text: String, kind: TokenKind, index: Int) {
        self.requestID = requestID
        self.text = text
        self.kind = kind
        self.index = index
    }
}

public enum ToolCallPhase: String, Codable, Sendable {
    case started
    case finished
}

public struct ToolCallEvent: Sendable, Equatable {
    public var requestID: UUID
    public var toolName: String
    public var phase: ToolCallPhase
    public var durationSeconds: Double?
    public var resultBytes: Int?

    public init(
        requestID: UUID,
        toolName: String,
        phase: ToolCallPhase,
        durationSeconds: Double? = nil,
        resultBytes: Int? = nil
    ) {
        self.requestID = requestID
        self.toolName = toolName
        self.phase = phase
        self.durationSeconds = durationSeconds
        self.resultBytes = resultBytes
    }
}

public struct UsageEvent: Sendable, Equatable {
    public var requestID: UUID
    public var promptTokens: Int
    public var cachedTokens: Int
    public var completionTokens: Int
    public var reasoningTokens: Int
    public var promptSeconds: Double?
    public var generationSeconds: Double?
    public var timeToFirstTokenSeconds: Double?

    public init(
        requestID: UUID,
        promptTokens: Int = 0,
        cachedTokens: Int = 0,
        completionTokens: Int = 0,
        reasoningTokens: Int = 0,
        promptSeconds: Double? = nil,
        generationSeconds: Double? = nil,
        timeToFirstTokenSeconds: Double? = nil
    ) {
        self.requestID = requestID
        self.promptTokens = promptTokens
        self.cachedTokens = cachedTokens
        self.completionTokens = completionTokens
        self.reasoningTokens = reasoningTokens
        self.promptSeconds = promptSeconds
        self.generationSeconds = generationSeconds
        self.timeToFirstTokenSeconds = timeToFirstTokenSeconds
    }
}

// MARK: - Jobs and Blender

public enum MediaJobKind: String, Codable, Sendable, CaseIterable {
    case image
    case video
    case mesh
    case speech
    case embedding
}

public struct JobProgressEvent: Sendable, Equatable {
    public var jobID: UUID
    public var kind: MediaJobKind
    public var step: Int
    public var totalSteps: Int
    public var previewPath: String?

    public init(jobID: UUID, kind: MediaJobKind, step: Int, totalSteps: Int, previewPath: String? = nil) {
        self.jobID = jobID
        self.kind = kind
        self.step = step
        self.totalSteps = totalSteps
        self.previewPath = previewPath
    }
}

public struct BlenderSceneDiffEvent: Sendable, Equatable {
    public var summary: String
    public var changedObjects: Int

    public init(summary: String, changedObjects: Int) {
        self.summary = summary
        self.changedObjects = changedObjects
    }
}

// MARK: - Errors and the event itself

public struct AppErrorEvent: Sendable, Equatable {
    public var domain: String
    public var message: String
    public var isRecoverable: Bool

    public init(domain: String, message: String, isRecoverable: Bool) {
        self.domain = domain
        self.message = message
        self.isRecoverable = isRecoverable
    }
}

/// Every progress surface subscribes to this one typed stream, so the sidebar,
/// Inspector, mascot and menu bar cannot disagree. New cases may be added; existing
/// cases are never repurposed.
public enum AppEvent: Sendable, Equatable {
    case engineState(EngineStateEvent)
    case downloadProgress(DownloadProgressEvent)
    case modelLoadProgress(ModelLoadProgressEvent)
    case promptProgress(PromptProgressEvent)
    case firstToken(FirstTokenEvent)
    case token(TokenEvent)
    case toolCall(ToolCallEvent)
    case usage(UsageEvent)
    case jobProgress(JobProgressEvent)
    case blenderSceneChanged(BlenderSceneDiffEvent)
    case error(AppErrorEvent)
    case hardwareScanned(HardwareSnapshot)
}
