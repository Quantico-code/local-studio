import CoreGraphics
import Foundation

/// Freebuff's review. The score is computed from the approved frame and the hero
/// capture, and every finding carries the exact form/material delta that closes it.
public enum ForgeCritic {
    public static func review(
        asset: ForgeAsset,
        direction: ForgeDirection,
        referencePath: String?,
        captures: [(label: String, path: String, image: CGImage)],
        attempt: Int,
        now: Date = Date()
    ) -> ForgeReview {
        let trim = asset.materials.first { $0.role == .trim } ?? direction.trimMaterial
        let approvedTrim = direction.trimMaterial.color

        guard let referencePath,
              let referenceImage = ForgeRender.loadImage(URL(fileURLWithPath: referencePath)) else {
            return blocked(
                asset: asset,
                referencePath: referencePath,
                captures: captures,
                attempt: attempt,
                reason: "The approved concept frame is missing, so there is nothing to compare against.",
                now: now
            )
        }
        guard let hero = captures.first else {
            return blocked(
                asset: asset,
                referencePath: referencePath,
                captures: captures,
                attempt: attempt,
                reason: "No capture came back from the render step.",
                now: now
            )
        }

        let reference = ForgeImageAnalysis.analyze(referenceImage)
        let capture = ForgeImageAnalysis.analyze(hero.image)
        let paletteDistance = ForgeImageAnalysis.paletteDistance(reference.palette, capture.palette)
        let materialDistance = trim.color.distance(to: approvedTrim)

        let coverageScore = 1 - min(1, abs(capture.coverage - reference.coverage) / max(reference.coverage * 0.30, 0.02))
        let aspectScore = 1 - min(1, abs(capture.aspect - reference.aspect) / max(reference.aspect * 0.22, 0.02))
        let edgeScore = 1 - min(1, abs(capture.edgeDensity - reference.edgeDensity) / max(reference.edgeDensity * 0.40, 0.015))
        let paletteScore = 1 - min(1, paletteDistance / 0.25)
        let materialScore = 1 - min(1, materialDistance / 0.45)

        let score = ForgeMath.clamp(
            coverageScore * 0.26
                + aspectScore * 0.14
                + edgeScore * 0.16
                + paletteScore * 0.22
                + materialScore * 0.22
        )

        var findings: [ForgeFinding] = []
        var patch = ForgeFormPatch()

        if coverageScore < 0.94 {
            let delta = (capture.coverage - reference.coverage) / max(reference.coverage, 0.0001)
            let directionWord = delta < 0 ? "lighter" : "heavier"
            patch.baseWidth = asset.target.baseWidth
            findings.append(
                ForgeFinding(
                    severity: coverageScore < 0.78 ? .major : .minor,
                    title: delta < 0 ? "Silhouette reads light" : "Silhouette reads heavy",
                    detail: String(
                        format: "Subject covers %.1f%% of the frame; the approved sheet covers %.1f%% (%+.0f%% %@).",
                        capture.coverage * 100,
                        reference.coverage * 100,
                        delta * 100,
                        directionWord
                    ),
                    fix: String(
                        format: "Set the base to %.2f m (now %.2f m) so the foot carries the same weight as the sheet.",
                        asset.target.baseWidth,
                        asset.form.baseWidth
                    ),
                    patch: ForgeFormPatch(baseWidth: asset.target.baseWidth)
                )
            )
        }

        if aspectScore < 0.94 {
            let delta = (capture.aspect - reference.aspect) / max(reference.aspect, 0.0001)
            patch.height = asset.target.height
            findings.append(
                ForgeFinding(
                    severity: aspectScore < 0.78 ? .major : .minor,
                    title: delta > 0 ? "Proportions read squat" : "Proportions read tall",
                    detail: String(
                        format: "Silhouette box is %.2f:1; the sheet is %.2f:1 (%+.0f%%).",
                        capture.aspect,
                        reference.aspect,
                        delta * 100
                    ),
                    fix: String(
                        format: "Set the height to %.2f m (now %.2f m); keep the shoulder and the trim height.",
                        asset.target.height,
                        asset.form.height
                    ),
                    patch: ForgeFormPatch(height: asset.target.height)
                )
            )
        }

        if edgeScore < 0.94 {
            let delta = (capture.edgeDensity - reference.edgeDensity) / max(reference.edgeDensity, 0.0001)
            patch.facets = asset.target.facets
            findings.append(
                ForgeFinding(
                    severity: edgeScore < 0.78 ? .major : .minor,
                    title: delta < 0 ? "Surfaces read too clean" : "Surfaces read too busy",
                    detail: String(
                        format: "Measured edge density is %.3f against %.3f on the sheet (%+.0f%%).",
                        capture.edgeDensity,
                        reference.edgeDensity,
                        delta * 100
                    ),
                    fix: String(
                        format: "Rebuild with %d facets (now %d) and keep the bevel at %.2f.",
                        asset.target.facets,
                        asset.form.facets,
                        asset.target.bevel
                    ),
                    patch: ForgeFormPatch(facets: asset.target.facets)
                )
            )
        }

        if paletteScore < 0.94 {
            findings.append(
                ForgeFinding(
                    severity: paletteScore < 0.78 ? .major : .minor,
                    title: "Palette drifts from the sheet",
                    detail: String(
                        format: "Weighted palette distance is %.2f; the approved frame is %@.",
                        paletteDistance,
                        direction.paletteSummary
                    ),
                    fix: "Return the trim and the glass to the approved swatches; the stone is already close. Compare against the frame, not the previous attempt.",
                    patch: ForgeFormPatch(trimColor: approvedTrim)
                )
            )
        }

        if materialScore < 0.94 {
            patch.trimColor = approvedTrim
            findings.append(
                ForgeFinding(
                    severity: materialScore < 0.78 ? .major : .minor,
                    title: "Trim is off the approved metal",
                    detail: String(
                        format: "Trim is %@ at %.2f roughness; the sheet says %@ on %@.",
                        trim.color.css,
                        trim.finish.roughness,
                        approvedTrim.css,
                        trim.name
                    ),
                    fix: "Restore the trim to \(approvedTrim.css). Keep the metal finish and the band height.",
                    patch: ForgeFormPatch(trimColor: approvedTrim)
                )
            )
        }

        if captures.count < 3 {
            findings.append(
                ForgeFinding(
                    severity: .blocking,
                    title: "Turntable is incomplete",
                    detail: "Only \(captures.count) captures came back; the brief asks for hero, front, side and detail.",
                    fix: "Re-run the capture step before reviewing."
                )
            )
        }

        findings.sort { $0.severity.weight > $1.severity.weight }
        let hasMajor = findings.contains { $0.severity == .major || $0.severity == .blocking }
        let accepted = !hasMajor && score >= 0.90
        let verdict: ForgeVerdict
        if accepted {
            verdict = .accepted
        } else if attempt >= asset.maxAttempts {
            verdict = .blocked
        } else {
            verdict = .needsWork
        }

        let metrics = ForgeMetrics(
            coverage: capture.coverage,
            referenceCoverage: reference.coverage,
            aspect: capture.aspect,
            referenceAspect: reference.aspect,
            edgeDensity: capture.edgeDensity,
            referenceEdgeDensity: reference.edgeDensity,
            paletteDistance: paletteDistance,
            materialDistance: materialDistance,
            score: score
        )

        let guidance = guidanceText(
            verdict: verdict,
            findings: findings,
            score: score,
            direction: direction,
            target: asset.target,
            current: asset.form,
            approvedTrim: approvedTrim,
            attempt: attempt
        )

        return ForgeReview(
            verdict: verdict,
            score: score,
            metrics: metrics,
            findings: findings,
            guidance: guidance,
            referencePath: referencePath,
            capturePath: hero.path,
            captureLabel: hero.label,
            attempt: attempt,
            reviewedAt: now
        )
    }

    // MARK: - Text

    private static func guidanceText(
        verdict: ForgeVerdict,
        findings: [ForgeFinding],
        score: Double,
        direction: ForgeDirection,
        target: ForgeForm,
        current: ForgeForm,
        approvedTrim: ForgeColor,
        attempt: Int
    ) -> String {
        let percent = Int((score * 100).rounded())
        if verdict == .accepted {
            let notes = findings.isEmpty
                ? "No notes worth sending."
                : "Small notes for the next round: " + findings.map(\.fix).joined(separator: " ")
            return "The hero frame matches the approved sheet at \(percent)%. Locking \(target.profile.title.lowercased()) and queuing the next asset. \(notes)"
        }

        let lead: String
        switch verdict {
        case .blocked:
            lead = "I am stopping the automatic loop at \(percent)% after attempt \(attempt). The gap is still:"
        case .needsWork:
            lead = "Good bones, but the capture is at \(percent)% against the approved sheet. The gap is:"
        case .accepted:
            lead = ""
        }
        let parts = findings.map { "\($0.title.lowercased()) — \($0.fix)" }
        let keep = "Keep the shoulder line, the plinth depth and the current 3/4 camera between attempts. Build to the sheet, not to your previous pass."
        let closing = verdict == .blocked
            ? "Leave this one for me to review; do not start the next asset."
            : "Rebuild, capture again and send the frames back."
        return ([lead] + parts.map { "- " + $0 } + [keep, closing]).joined(separator: "\n")
    }

    private static func blocked(
        asset: ForgeAsset,
        referencePath: String?,
        captures: [(label: String, path: String, image: CGImage)],
        attempt: Int,
        reason: String,
        now: Date
    ) -> ForgeReview {
        let metrics = ForgeMetrics(
            coverage: 0,
            referenceCoverage: 0,
            aspect: 1,
            referenceAspect: 1,
            edgeDensity: 0,
            referenceEdgeDensity: 0,
            paletteDistance: 1,
            materialDistance: 1,
            score: 0
        )
        return ForgeReview(
            verdict: .blocked,
            score: 0,
            metrics: metrics,
            findings: [
                ForgeFinding(severity: .blocking, title: "Review could not run", detail: reason, fix: "Fix the missing frame and retry the asset.")
            ],
            guidance: reason,
            referencePath: referencePath,
            capturePath: captures.first?.path,
            captureLabel: captures.first?.label ?? "—",
            attempt: attempt,
            reviewedAt: now
        )
    }
}
