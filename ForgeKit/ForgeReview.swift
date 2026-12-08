import Foundation

public enum ForgeFindingSeverity: String, Codable, Sendable, CaseIterable {
    case blocking
    case major
    case minor

    public var title: String {
        switch self {
        case .blocking: return "Blocking"
        case .major: return "Major"
        case .minor: return "Minor"
        }
    }

    public var weight: Double {
        switch self {
        case .blocking: return 3
        case .major: return 2
        case .minor: return 1
        }
    }
}

public struct ForgeFinding: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var severity: ForgeFindingSeverity
    public var title: String
    public var detail: String
    public var fix: String
    public var patch: ForgeFormPatch

    public init(
        id: UUID = UUID(),
        severity: ForgeFindingSeverity,
        title: String,
        detail: String,
        fix: String,
        patch: ForgeFormPatch = ForgeFormPatch()
    ) {
        self.id = id
        self.severity = severity
        self.title = title
        self.detail = detail
        self.fix = fix
        self.patch = patch
    }
}

/// Measured from the pixels, not typed in: silhouette coverage and proportion come
/// from the alpha mask, the palette from a quantised histogram, edges from a luma
/// gradient, and the material score from the briefed trim colour.
public struct ForgeMetrics: Codable, Equatable, Sendable {
    public var coverage: Double
    public var referenceCoverage: Double
    public var aspect: Double
    public var referenceAspect: Double
    public var edgeDensity: Double
    public var referenceEdgeDensity: Double
    public var paletteDistance: Double
    public var materialDistance: Double
    public var score: Double

    public init(
        coverage: Double,
        referenceCoverage: Double,
        aspect: Double,
        referenceAspect: Double,
        edgeDensity: Double,
        referenceEdgeDensity: Double,
        paletteDistance: Double,
        materialDistance: Double,
        score: Double
    ) {
        self.coverage = coverage
        self.referenceCoverage = referenceCoverage
        self.aspect = aspect
        self.referenceAspect = referenceAspect
        self.edgeDensity = edgeDensity
        self.referenceEdgeDensity = referenceEdgeDensity
        self.paletteDistance = paletteDistance
        self.materialDistance = materialDistance
        self.score = score
    }

    public var coverageDelta: Double {
        referenceCoverage > 0 ? (coverage - referenceCoverage) / referenceCoverage : 0
    }

    public var aspectDelta: Double {
        referenceAspect > 0 ? (aspect - referenceAspect) / referenceAspect : 0
    }

    public var coverageMatch: Double {
        1 - min(1, abs(coverage - referenceCoverage) / max(referenceCoverage * 0.30, 0.02))
    }

    public var aspectMatch: Double {
        1 - min(1, abs(aspect - referenceAspect) / max(referenceAspect * 0.22, 0.02))
    }

    public var edgeMatch: Double {
        1 - min(1, abs(edgeDensity - referenceEdgeDensity) / max(referenceEdgeDensity * 0.40, 0.015))
    }

    public var paletteMatch: Double {
        1 - min(1, paletteDistance / 0.25)
    }

    public var materialMatch: Double {
        1 - min(1, materialDistance / 0.45)
    }
}

public enum ForgeVerdict: String, Codable, Sendable {
    case accepted
    case needsWork
    case blocked

    public var title: String {
        switch self {
        case .accepted: return "Accepted"
        case .needsWork: return "Needs a revision"
        case .blocked: return "Needs you"
        }
    }
}

public struct ForgeReview: Identifiable, Codable, Equatable, Sendable {
    public var id: UUID
    public var verdict: ForgeVerdict
    public var score: Double
    public var metrics: ForgeMetrics
    public var findings: [ForgeFinding]
    public var guidance: String
    public var referencePath: String?
    public var capturePath: String?
    public var captureLabel: String
    public var attempt: Int
    public var reviewedAt: Date

    public init(
        id: UUID = UUID(),
        verdict: ForgeVerdict,
        score: Double,
        metrics: ForgeMetrics,
        findings: [ForgeFinding],
        guidance: String,
        referencePath: String?,
        capturePath: String?,
        captureLabel: String,
        attempt: Int,
        reviewedAt: Date = Date()
    ) {
        self.id = id
        self.verdict = verdict
        self.score = score
        self.metrics = metrics
        self.findings = findings
        self.guidance = guidance
        self.referencePath = referencePath
        self.capturePath = capturePath
        self.captureLabel = captureLabel
        self.attempt = attempt
        self.reviewedAt = reviewedAt
    }

    public var patch: ForgeFormPatch {
        var merged = ForgeFormPatch()
        for finding in findings {
            if let value = finding.patch.baseWidth { merged.baseWidth = value }
            if let value = finding.patch.height { merged.height = value }
            if let value = finding.patch.facets { merged.facets = value }
            if let value = finding.patch.bevel { merged.bevel = value }
            if let value = finding.patch.trim { merged.trim = value }
            if let value = finding.patch.trimColor { merged.trimColor = value }
        }
        return merged
    }
}
