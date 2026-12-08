import Foundation

public enum ForgeAssetStatus: String, Codable, Sendable {
    case queued
    case building
    case review
    case needsWork
    case accepted
    case blocked

    public var title: String {
        switch self {
        case .queued: return "Queued"
        case .building: return "Building"
        case .review: return "In review"
        case .needsWork: return "Revising"
        case .accepted: return "Locked"
        case .blocked: return "Blocked"
        }
    }

    public var isTerminal: Bool { self == .accepted || self == .blocked }
}

public struct ForgeAsset: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var role: String
    public var round: Int
    public var briefLine: String
    public var target: ForgeForm
    public var form: ForgeForm
    /// The direction's materials as this build holds them. A first pass can drift
    /// the trim; the review compares this copy, not the ideal direction.
    public var materials: [ForgeMaterial]
    public var budget: Int
    public var attempt: Int
    public var maxAttempts: Int
    public var status: ForgeAssetStatus
    public var steps: [ForgeStep]
    public var review: ForgeReview?
    /// Notes you send while a rebuild is in flight. They are consumed by the next
    /// critique, so they cannot resurrect an old step or silently change this build.
    public var queuedNotes: String?
    /// Every review this asset received, oldest first. The latest lives in
    /// `review`; the history is what shows the loop actually converged.
    public var reviews: [ForgeReview]
    public var score: Double?
    public var lockedAt: Date?

    public init(
        id: String,
        name: String,
        role: String,
        round: Int,
        briefLine: String,
        target: ForgeForm,
        form: ForgeForm,
        materials: [ForgeMaterial] = [],
        budget: Int,
        attempt: Int = 1,
        maxAttempts: Int = 3,
        status: ForgeAssetStatus = .queued,
        steps: [ForgeStep] = [],
        review: ForgeReview? = nil,
        queuedNotes: String? = nil,
        reviews: [ForgeReview] = [],
        score: Double? = nil,
        lockedAt: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.round = round
        self.briefLine = briefLine
        self.target = target
        self.form = form
        self.materials = materials
        self.budget = budget
        self.attempt = attempt
        self.maxAttempts = maxAttempts
        self.status = status
        self.steps = steps
        self.review = review
        self.queuedNotes = queuedNotes
        self.reviews = reviews
        self.score = score
        self.lockedAt = lockedAt
    }

    public var acceptedHero: ForgeArtifact? {
        guard status == .accepted else { return nil }
        let captureStep = steps.last { $0.kind == .captures && $0.status == .done }
        return captureStep?.artifacts.first
    }

    public var activeStep: ForgeStep? {
        steps.first { $0.status == .running } ?? steps.first { $0.status == .pending }
    }

    public var completedStepCount: Int {
        steps.filter { $0.status == .done }.count
    }

    public var progress: Double {
        guard !steps.isEmpty else { return 0 }
        let total = steps.reduce(0) { $0 + 1.0 / Double(max(1, $1.kind.ticks)) }
        let done = steps.reduce(0.0) { partial, step in
            let share = 1.0 / Double(max(1, step.kind.ticks))
            switch step.status {
            case .done, .skipped: return partial + share
            case .running: return partial + share * ForgeMath.clamp(step.progress)
            case .failed, .pending: return partial
            }
        }
        return total > 0 ? ForgeMath.clamp(done / total) : 0
    }
}

public enum ForgeRunPhase: String, Codable, Sendable {
    case idle
    case running
    case paused
    case complete
    case blocked

    public var title: String {
        switch self {
        case .idle: return "Ready"
        case .running: return "Running"
        case .paused: return "Paused"
        case .complete: return "Complete"
        case .blocked: return "Needs attention"
        }
    }
}

public enum ForgeLogTone: String, Codable, Sendable {
    case info
    case good
    case warn
}

public struct ForgeLogEntry: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var date: Date
    public var actor: ForgeActor
    public var message: String
    public var tone: ForgeLogTone
    public var assetID: String?

    public init(
        id: UUID = UUID(),
        date: Date = Date(),
        actor: ForgeActor,
        message: String,
        tone: ForgeLogTone = .info,
        assetID: String? = nil
    ) {
        self.id = id
        self.date = date
        self.actor = actor
        self.message = message
        self.tone = tone
        self.assetID = assetID
    }
}

public struct ForgeAssetSeed: Codable, Equatable, Sendable, Identifiable {
    public var id: String
    public var name: String
    public var role: String
    public var round: Int
    public var briefLine: String
    public var target: ForgeForm
    public var deviation: ForgeFormDeviation
    public var budget: Int

    public init(
        id: String,
        name: String,
        role: String,
        round: Int,
        briefLine: String,
        target: ForgeForm,
        deviation: ForgeFormDeviation,
        budget: Int
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.round = round
        self.briefLine = briefLine
        self.target = target
        self.deviation = deviation
        self.budget = budget
    }
}

/// How far Qwen's first pass is from the sheet. This is what the review is meant
/// to catch, and the patch from the review is what closes it.
public struct ForgeFormDeviation: Codable, Equatable, Sendable {
    public var baseScale: Double
    public var heightScale: Double
    public var facetDelta: Int
    public var trimMix: Double
    public var trimTarget: ForgeColor?
    public var bevelScale: Double

    public init(
        baseScale: Double = 1,
        heightScale: Double = 1,
        facetDelta: Int = 0,
        trimMix: Double = 0,
        trimTarget: ForgeColor? = nil,
        bevelScale: Double = 1
    ) {
        self.baseScale = baseScale
        self.heightScale = heightScale
        self.facetDelta = facetDelta
        self.trimMix = trimMix
        self.trimTarget = trimTarget
        self.bevelScale = bevelScale
    }

    public func applied(to form: ForgeForm) -> ForgeForm {
        var copy = form
        copy.baseWidth *= baseScale
        copy.height *= heightScale
        copy.facets += facetDelta
        copy.bevel *= bevelScale
        return copy.clamped
    }
}

public struct ForgeDirection: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var pitch: String
    public var artDirection: String
    public var palette: [ForgeColor]
    public var materials: [ForgeMaterial]
    public var assets: [ForgeAssetSeed]
    public var roundCount: Int

    public init(
        id: String,
        title: String,
        pitch: String,
        artDirection: String,
        palette: [ForgeColor],
        materials: [ForgeMaterial],
        assets: [ForgeAssetSeed],
        roundCount: Int
    ) {
        self.id = id
        self.title = title
        self.pitch = pitch
        self.artDirection = artDirection
        self.palette = palette
        self.materials = materials
        self.assets = assets
        self.roundCount = roundCount
    }

    public var bodyMaterial: ForgeMaterial {
        materials.first { $0.role == .body } ?? materials[0]
    }

    public var trimMaterial: ForgeMaterial {
        materials.first { $0.role == .trim } ?? materials[0]
    }

    public var paletteSummary: String {
        palette.map(\.css).joined(separator: "  ")
    }

    public func targetForm(for assetID: String) -> ForgeForm? {
        assets.first { $0.id == assetID }?.target
    }
}

public struct ForgeRun: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var direction: ForgeDirection
    public var assets: [ForgeAsset]
    public var phase: ForgeRunPhase
    public var log: [ForgeLogEntry]
    public var startedAt: Date
    public var updatedAt: Date
    public var revision: Int
    public var summaryPath: String?
    public var summaryCaption: String?

    public init(
        id: UUID = UUID(),
        direction: ForgeDirection,
        assets: [ForgeAsset],
        phase: ForgeRunPhase = .idle,
        log: [ForgeLogEntry] = [],
        startedAt: Date = Date(),
        updatedAt: Date = Date(),
        revision: Int = 0,
        summaryPath: String? = nil,
        summaryCaption: String? = nil
    ) {
        self.id = id
        self.direction = direction
        self.assets = assets
        self.phase = phase
        self.log = log
        self.startedAt = startedAt
        self.updatedAt = updatedAt
        self.revision = revision
        self.summaryPath = summaryPath
        self.summaryCaption = summaryCaption
    }

    public var acceptedCount: Int {
        assets.filter { $0.status == .accepted }.count
    }

    public var currentRound: Int {
        let open = assets.filter { !$0.status.isTerminal }
        return open.map(\.round).min() ?? direction.roundCount
    }

    public var activeAsset: ForgeAsset? {
        assets.first { $0.status == .building || $0.status == .review || $0.status == .needsWork }
            ?? assets.first { $0.status == .queued }
    }

    public var totalFindings: Int {
        assets.reduce(0) { $0 + ($1.review?.findings.count ?? 0) }
    }

    public var averageScore: Double? {
        let scores = assets.compactMap(\.score)
        guard !scores.isEmpty else { return nil }
        return scores.reduce(0, +) / Double(scores.count)
    }
}
