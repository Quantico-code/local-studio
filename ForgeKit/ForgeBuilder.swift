import CoreGraphics
import Foundation

public struct ForgeBuildPlan: Equatable, Sendable {
    public var fluxPrompt: String
    public var negativePrompt: String
    public var seed: Int
    public var steps: Int
    public var trellisPrompt: String
    public var textureBrief: String
    public var objective: String

    public init(
        fluxPrompt: String,
        negativePrompt: String,
        seed: Int,
        steps: Int,
        trellisPrompt: String,
        textureBrief: String,
        objective: String
    ) {
        self.fluxPrompt = fluxPrompt
        self.negativePrompt = negativePrompt
        self.seed = seed
        self.steps = steps
        self.trellisPrompt = trellisPrompt
        self.textureBrief = textureBrief
        self.objective = objective
    }
}

/// Turns a brief into prompts, renders the approved frame, builds the proxy mesh and
/// writes the captures. The prose is the record of the handoff; the pixels and the
/// OBJ are the actual work product.
public enum ForgeBuilder {
    public static func buildMaterials(direction: ForgeDirection, seed: ForgeAssetSeed) -> [ForgeMaterial] {
        direction.materials.map { material in
            guard material.role == .trim, let target = seed.deviation.trimTarget else { return material }
            var copy = material
            copy.color = material.color.mixed(with: target, amount: seed.deviation.trimMix)
            return copy
        }
    }

    public static func initialForm(for seed: ForgeAssetSeed) -> ForgeForm {
        seed.deviation.applied(to: seed.target)
    }

    public static func plan(asset: ForgeAsset, direction: ForgeDirection) -> ForgeBuildPlan {
        let palette = direction.palette.map(\.css).joined(separator: ", ")
        let materialLine = asset.materials
            .map { "\($0.name) (\($0.role.rawValue), \($0.color.css), \($0.finish.title.lowercased()))" }
            .joined(separator: "; ")
        let fluxPrompt = "\(asset.name) — \(asset.target.profile.silhouette). \(direction.artDirection) Materials: \(materialLine). Palette \(palette). Single object, three-quarter view, neutral rim light, transparent ground, no text, no extra props."
        let negative = "text, watermark, logo, extra objects, cropped silhouette, busy background, heavy bloom"
        let trellisPrompt = "single \(asset.name.lowercased()), \(asset.target.profile.title.lowercased()), \(asset.form.summary), watertight, centered pivot, PBR \(asset.materials.map(\.name).joined(separator: " + ")), \(asset.budget) triangle budget"
        let textureBrief = asset.materials
            .map { "\($0.name) [\($0.role.rawValue)]: \($0.texture.recipe)" }
            .joined(separator: "\n")
        let objective = "Match the approved frame at every camera, keep the trim on brief, stay inside \(asset.budget) tris."
        return ForgeBuildPlan(
            fluxPrompt: fluxPrompt,
            negativePrompt: negative,
            seed: Int(asset.target.seed % 900_000),
            steps: 32,
            trellisPrompt: trellisPrompt,
            textureBrief: textureBrief,
            objective: objective
        )
    }

    // MARK: - Step construction

    public static func initialSteps(asset: ForgeAsset, direction: ForgeDirection) -> [ForgeStep] {
        let plan = plan(asset: asset, direction: direction)
        return [
            ForgeStep(
                kind: .brief,
                detail: "To Qwen 4 — \(asset.name) (\(asset.role), round \(asset.round)).\n\n\(asset.briefLine)\n\nDirection: \(direction.artDirection)\nMaterials: \(asset.materials.map { "\($0.name) \($0.color.css)" }.joined(separator: ", ")).\nBudget: \(asset.budget) tris. The approved frame arrives next; build to it, not to your own taste.",
                prompt: "asset=\(asset.id) role=\(asset.role) round=\(asset.round) budget=\(asset.budget)",
                attempt: 1
            ),
            ForgeStep(
                kind: .interpret,
                detail: "Read the brief. Building \(asset.form.summary) with \(asset.materials.count) materials. I will use the approved frame as the image-to-3D input and keep the pivot centred.\n\nObjective: \(plan.objective)",
                prompt: plan.fluxPrompt + "\n\n" + plan.trellisPrompt,
                attempt: 1
            ),
            ForgeStep(
                kind: .concept,
                detail: "Flux · request an approved concept frame. Three-quarter view, neutral rim, transparent ground, seed \(plan.seed), \(plan.steps) steps. Freebuff signs this frame off before it becomes the reference.",
                prompt: "flux.2-pro\nprompt: \(plan.fluxPrompt)\nnegative: \(plan.negativePrompt)\nseed: \(plan.seed)\nsteps: \(plan.steps)\nsize: 512×512",
                attempt: 1
            ),
            ForgeStep(
                kind: .textures,
                detail: "Flux · lay out the material sheet.\n\(plan.textureBrief)",
                prompt: "material sheet\n\(plan.textureBrief)",
                attempt: 1
            ),
            ForgeStep(
                kind: .mesh,
                detail: "Trellis.2 · image-to-3D from the approved frame. \(asset.form.summary). Budget \(asset.budget) tris.",
                prompt: plan.trellisPrompt,
                attempt: 1
            ),
            ForgeStep(
                kind: .captures,
                detail: "Capture · hero 3/4, front, side and a close detail at 420². Neutral transparent background and a fixed light rig so the numbers compare.",
                prompt: "capture --views hero,front,side,detail --size 420 --background transparent",
                attempt: 1
            ),
            ForgeStep(
                kind: .review,
                detail: "Compare the hero capture to the approved frame. Coverage, proportions, palette, edges and trim are measured from the pixels, then every gap becomes a build instruction.",
                attempt: 1
            )
        ]
    }

    public static func revisionSteps(asset: ForgeAsset, attempt: Int) -> [ForgeStep] {
        let plan = plan(asset: asset, direction: ForgeDirection.empty)
        return [
            ForgeStep(
                kind: .mesh,
                detail: "Trellis.2 · rebuild from the approved frame with the new form. \(asset.form.summary). Budget \(asset.budget) tris.",
                prompt: plan.trellisPrompt,
                attempt: attempt
            ),
            ForgeStep(
                kind: .captures,
                detail: "Capture · same four views and the same rig, so attempt \(attempt) is comparable to the sheet.",
                prompt: "capture --views hero,front,side,detail --size 420 --background transparent --attempt \(attempt)",
                attempt: attempt
            ),
            ForgeStep(
                kind: .review,
                detail: "Compare attempt \(attempt) to the approved frame. The sheet does not move between revisions.",
                attempt: attempt
            )
        ]
    }

    public static func critiqueStep(for review: ForgeReview) -> ForgeStep {
        ForgeStep(
            kind: .critique,
            detail: "Freebuff · notes to Qwen 4:\n\(review.guidance)",
            prompt: review.patch.summary.joined(separator: " · "),
            attempt: review.attempt,
            artifacts: [
                ForgeArtifact(
                    kind: .note,
                    label: "Notes to Qwen 4",
                    caption: review.guidance
                )
            ]
        )
    }

    public static func reviseStep(for review: ForgeReview) -> ForgeStep {
        let summary = review.patch.summary
        return ForgeStep(
            kind: .revise,
            detail: "Qwen 4 · applying the notes: \(summary.isEmpty ? "keep the form, tighten the surface" : summary.joined(separator: ", ")).",
            prompt: summary.joined(separator: " · "),
            attempt: review.attempt
        )
    }

    public static func lockStep(for asset: ForgeAsset) -> ForgeStep {
        let percent = Int(((asset.score ?? 0) * 100).rounded())
        return ForgeStep(
            kind: .lock,
            detail: "Accepted at \(percent)% against the approved frame. Locking \(asset.name) for the set and moving on.",
            attempt: asset.attempt
        )
    }

    public static func blockedStep(for asset: ForgeAsset) -> ForgeStep {
        ForgeStep(
            kind: .blocked,
            detail: "Stopped automatic revisions for \(asset.name) after \(asset.attempt) attempt(s). The remaining deltas are in the review panel; nothing else will queue for this asset.",
            attempt: asset.attempt
        )
    }


}

private extension ForgeDirection {
    /// Revision prompts reuse the plan only for the mesh line; an empty direction
    /// makes it explicit that no new art direction was invented between attempts.
    static var empty: ForgeDirection {
        ForgeDirection(
            id: "revision",
            title: "Revision",
            pitch: "",
            artDirection: "",
            palette: [],
            materials: [],
            assets: [],
            roundCount: 0
        )
    }
}
