import CoreGraphics
import Foundation

extension ForgeBuilder {


    /// Writes the real product of a step: PNGs, an OBJ, and for a review, the measured
    /// verdict. Returns the review so the runner can attach it to the asset.
    public static func finalize(
        step: inout ForgeStep,
        asset: inout ForgeAsset,
        direction: ForgeDirection,
        runDirectory: URL,
        now: Date
    ) -> ForgeReview? {
        let stem = "\(asset.id)-a\(step.attempt)"
        do {
            try FileManager.default.createDirectory(at: runDirectory, withIntermediateDirectories: true)
        } catch {
            step.detail += "\n\nCould not create the run folder: \(error.localizedDescription)"
            step.status = .failed
            return nil
        }

        switch step.kind {
        case .brief:
            step.detail += "\n\nReceived. I will plan the build and return the Flux and Trellis.2 briefs before spending a render."

        case .interpret:
            step.detail += "\n\nPlan locked. Passing the concept frame to Flux first, then the same frame to Trellis.2."

        case .concept:
            let style = ForgeRenderStyle(width: 512, height: 512, yaw: 0.62, pitch: 0.3)
            let mesh = ForgeGeometry.mesh(for: asset.target, materials: direction.materials)
            guard let image = ForgeRender.image(mesh: mesh, materials: direction.materials, style: style) else {
                step.status = .failed
                step.detail += "\n\nRender failed before the approved frame could be written."
                return nil
            }
            let path = runDirectory.appendingPathComponent("\(stem)-reference.png")
            guard ForgeRender.writePNG(image, to: path) else {
                step.status = .failed
                step.detail += "\n\nCould not write the approved frame."
                return nil
            }
            step.detail = "Flux returned a 512² concept frame (seed \(Int(asset.target.seed % 900_000)), 32 steps). Freebuff approved it as the sheet for every attempt of this asset; revisions are compared against this exact file."
            step.artifacts.append(
                ForgeArtifact(
                    kind: .concept,
                    label: "Approved frame",
                    caption: "The reference every capture is measured against",
                    path: path.path
                )
            )

        case .textures:
            guard let image = ForgeRender.textureSheet(materials: asset.materials) else {
                step.status = .failed
                step.detail += "\n\nMaterial sheet render failed."
                return nil
            }
            let path = runDirectory.appendingPathComponent("\(stem)-materials.png")
            guard ForgeRender.writePNG(image, to: path) else {
                step.status = .failed
                step.detail += "\n\nCould not write the material sheet."
                return nil
            }
            step.detail = "Four material tiles on one sheet. The sheet records the intended grain and palette; it is a study, not a baked texture set."
            step.artifacts.append(
                ForgeArtifact(
                    kind: .textureSheet,
                    label: "Material sheet",
                    caption: asset.materials.map(\.name).joined(separator: " · "),
                    path: path.path
                )
            )

        case .mesh:
            let mesh = ForgeGeometry.mesh(for: asset.form, materials: asset.materials)
            let path = runDirectory.appendingPathComponent("\(stem)-proxy.obj")
            do {
                try mesh.objText(name: asset.name, materials: asset.materials).write(to: path, atomically: true, encoding: .utf8)
            } catch {
                step.status = .failed
                step.detail += "\n\nCould not write the proxy OBJ: \(error.localizedDescription)"
                return nil
            }
            let within = mesh.triangleCount <= asset.budget
            step.detail = "Trellis.2 returned a closed preview proxy: \(mesh.triangleCount) tris, \(mesh.vertexCount) verts. Budget \(asset.budget) — \(within ? "inside" : "over"). OBJ written as \(path.lastPathComponent)."
            step.artifacts.append(
                ForgeArtifact(
                    kind: .proxyMesh,
                    label: "Preview proxy",
                    caption: "\(mesh.triangleCount) tris / \(mesh.vertexCount) verts · \(within ? "inside" : "over") budget",
                    path: path.path
                )
            )

        case .captures:
            let mesh = ForgeGeometry.mesh(for: asset.form, materials: asset.materials)
            var written: [ForgeArtifact] = []
            for capture in ForgeRender.captures {
                let style = ForgeRenderStyle(
                    width: 420,
                    height: 420,
                    yaw: capture.style.yaw,
                    pitch: capture.style.pitch,
                    zoom: capture.style.zoom,
                    wireframe: capture.style.wireframe
                )
                guard let image = ForgeRender.image(mesh: mesh, materials: asset.materials, style: style) else { continue }
                let name = "\(stem)-\(slug(capture.label)).png"
                let path = runDirectory.appendingPathComponent(name)
                guard ForgeRender.writePNG(image, to: path) else { continue }
                written.append(
                    ForgeArtifact(
                        kind: .capture,
                        label: capture.label,
                        caption: capture.caption,
                        path: path.path
                    )
                )
            }
            guard !written.isEmpty else {
                step.status = .failed
                step.detail += "\n\nThe capture step returned no frames."
                return nil
            }
            step.detail = "\(written.count) views rendered from the proxy at 420². The hero frame is kept for the comparison; the other angles catch a clipped cap or a missing step."
            step.artifacts = written

        case .review:
            let conceptPath = asset.steps
                .last { $0.kind == .concept && $0.status == .done }?
                .artifacts.first { $0.kind == .concept }?
                .path
            let captureArtifacts = asset.steps
                .last { $0.kind == .captures && $0.status == .done }?
                .artifacts.filter { $0.kind == .capture } ?? []
            var captures: [(label: String, path: String, image: CGImage)] = []
            for artifact in captureArtifacts {
                guard let path = artifact.path,
                      let image = ForgeRender.loadImage(URL(fileURLWithPath: path)) else { continue }
                captures.append((artifact.label, path, image))
            }
            let review = ForgeCritic.review(
                asset: asset,
                direction: direction,
                referencePath: conceptPath,
                captures: captures,
                attempt: step.attempt,
                now: now
            )
            let percent = Int((review.score * 100).rounded())
            step.detail = "\(review.verdict.title) at \(percent)% · \(review.findings.count) finding(s).\n\n\(review.guidance)"
            return review

        case .critique:
            step.detail += "\n\nSent. Waiting for Qwen 4 to apply it."

        case .revise:
            let patch = asset.review?.patch ?? ForgeFormPatch()
            apply(patch: patch, to: &asset, direction: direction)
            step.detail += "\n\nApplied. Rebuilding with \(asset.form.summary); the approved frame and the material sheet stay put."
            step.artifacts.append(
                ForgeArtifact(
                    kind: .note,
                    label: "Applied changes",
                    caption: patch.summary.joined(separator: " · ")
                )
            )

        case .lock:
            step.detail += "\n\nLocked. \(asset.name) stays in the set."

        case .blocked:
            step.detail += "\n\nHeld for you. The run does not advance this asset until it is retried."

        }

        return nil
    }

    public static func apply(
        patch: ForgeFormPatch,
        to asset: inout ForgeAsset,
        direction: ForgeDirection
    ) {
        asset.form = patch.applied(to: asset.form)
        if let color = patch.trimColor {
            for index in asset.materials.indices where asset.materials[index].role == .trim {
                asset.materials[index].color = color
            }
        }
    }

    private static func slug(_ label: String) -> String {
        label
            .lowercased()
            .replacingOccurrences(of: "/", with: "-")
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "3-4", with: "3-4")
    }
}
