import Foundation

public struct ForgeTickOutcome: Equatable, Sendable {
    public var changed: Bool
    public var completedStep: Bool

    public init(changed: Bool, completedStep: Bool) {
        self.changed = changed
        self.completedStep = completedStep
    }

    public static let idle = ForgeTickOutcome(changed: false, completedStep: false)
}

/// The run loop. One tick advances the current step; when the step finishes, the
/// builder writes its artifact and the director's review may append the next work.
/// The runner owns the run folder, so a reload can show the same frames again.
public struct ForgeRunner: Sendable {
    public internal(set) var run: ForgeRun
    public let root: URL
    public let maxAttempts: Int

    public init(
        direction: ForgeDirection = ForgeCatalogue.defaultDirection,
        root: URL,
        maxAttempts: Int = 3,
        runID: UUID = UUID(),
        now: Date = Date()
    ) {
        self.root = root
        self.maxAttempts = maxAttempts
        let assets = direction.assets.map { seed in
            ForgeAsset(
                id: seed.id,
                name: seed.name,
                role: seed.role,
                round: seed.round,
                briefLine: seed.briefLine,
                target: seed.target,
                form: ForgeBuilder.initialForm(for: seed),
                materials: ForgeBuilder.buildMaterials(direction: direction, seed: seed),
                budget: seed.budget,
                maxAttempts: maxAttempts,
                status: .queued
            )
        }
        var run = ForgeRun(
            id: runID,
            direction: direction,
            assets: assets,
            phase: .idle,
            startedAt: now,
            updatedAt: now
        )
        run.log = [
            ForgeLogEntry(
                date: now,
                actor: .freebuff,
                message: "Direction set: \(direction.title). \(direction.pitch)"
            ),
            ForgeLogEntry(
                date: now,
                actor: .freebuff,
                message: "Materials decided: \(direction.materials.map { "\($0.name) \($0.color.css)" }.joined(separator: ", ")). Texture brief attached to every asset."
            ),
            ForgeLogEntry(
                date: now,
                actor: .freebuff,
                message: "\(assets.count) assets across \(direction.roundCount) rounds. Handing \(assets.first?.name ?? "the first asset") to Qwen 4 when the run starts."
            )
        ]
        self.run = run
    }

    public init(run: ForgeRun, root: URL, maxAttempts: Int = 3) {
        self.run = run
        self.root = root
        self.maxAttempts = maxAttempts
        if self.run.phase == .running {
            self.run.phase = .paused
        }
    }

    public var runDirectory: URL {
        root.appendingPathComponent("runs", isDirectory: true)
            .appendingPathComponent(run.id.uuidString, isDirectory: true)
    }

    public var stateURL: URL {
        root.appendingPathComponent("run.json", isDirectory: false)
    }

    public var isFinished: Bool {
        run.phase == .complete || run.phase == .blocked
    }

    // MARK: - Control

    public mutating func start(now: Date = Date()) {
        guard run.phase == .idle || run.phase == .paused else { return }
        run.phase = .running
        run.updatedAt = now
        if !run.log.contains(where: { $0.message.hasPrefix("Run started") }) {
            log(.freebuff, "Run started. Directing \(run.direction.assets.count) assets in \(run.direction.roundCount) rounds.", now: now)
        }
        save()
    }

    public mutating func pause(now: Date = Date(), logged: Bool = true) {
        guard run.phase == .running else { return }
        run.phase = .paused
        run.updatedAt = now
        if logged {
            log(.freebuff, "Paused by you. Nothing new is dispatched until you resume.", tone: .warn, now: now)
        }
        save()
    }

    public mutating func resume(now: Date = Date()) {
        guard run.phase == .paused else { return }
        run.phase = .running
        run.updatedAt = now
        log(.freebuff, "Resumed.", now: now)
        save()
    }

    /// Applies your edited notes instead of the generated critique, then gets out of
    /// the way. Only valid while the current asset is between attempts.
    @discardableResult
    public mutating func sendNotes(_ text: String, now: Date = Date()) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = activeAssetIndex(),
              var review = run.assets[index].review,
              review.verdict == .needsWork else { return false }
        let name = run.assets[index].name
        let assetID = run.assets[index].id
        var steps = run.assets[index].steps
        let lastReviewIndex = steps.lastIndex(where: { $0.kind == .review })
        let critiqueIndex = steps.indices.last { candidate in
            guard steps[candidate].kind == .critique else { return false }
            if let lastReviewIndex, candidate < lastReviewIndex { return false }
            return steps[candidate].status == .pending || steps[candidate].status == .running
        }
        if let critiqueIndex {
            review.guidance = trimmed
            run.assets[index].review = review
            var critique = steps[critiqueIndex]
            critique.status = .pending
            critique.progress = 0
            critique.startedAt = nil
            critique.finishedAt = nil
            critique.detail = "Freebuff · notes revised by you:\n\(trimmed)"
            critique.artifacts = [
                ForgeArtifact(kind: .note, label: "Notes to Qwen 4", caption: trimmed)
            ]
            steps[critiqueIndex] = critique
            // If the paired revise already started, send it back to pending too so it
            // applies the edited critique instead of completing the old one.
            if let reviseIndex = steps[(critiqueIndex + 1)...].firstIndex(where: { $0.kind == .revise }),
               steps[reviseIndex].status == .running {
                var revise = steps[reviseIndex]
                revise.status = .pending
                revise.progress = 0
                revise.startedAt = nil
                revise.finishedAt = nil
                steps[reviseIndex] = revise
            }
            run.assets[index].queuedNotes = nil
            if run.assets[index].status != .needsWork { run.assets[index].status = .needsWork }
            log(
                .freebuff,
                "Your notes replaced the critique for \(name). The measured patch still drives the form.",
                tone: .info,
                assetID: assetID,
                now: now
            )
        } else {
            // A rebuild is already in flight; its prompts are written. Hold the notes
            // for the next critique instead of resurrecting the previous one.
            run.assets[index].queuedNotes = trimmed
            log(
                .freebuff,
                "Notes held for \(name)'s next critique. The rebuild in flight keeps the measured patch.",
                tone: .info,
                assetID: assetID,
                now: now
            )
        }
        run.assets[index].steps = steps
        run.phase = .running
        run.updatedAt = now
        save()
        return true
    }

    /// Your override. Skips whatever the director still had pending for this asset.
    @discardableResult
    public mutating func acceptNow(now: Date = Date()) -> Bool {
        guard let index = activeAssetIndex(), run.assets[index].review != nil else { return false }
        for stepIndex in run.assets[index].steps.indices where !run.assets[index].steps[stepIndex].status.isTerminal {
            run.assets[index].steps[stepIndex].status = .skipped
            run.assets[index].steps[stepIndex].finishedAt = now
        }
        run.assets[index].status = .review
        run.assets[index].steps.append(ForgeBuilder.lockStep(for: run.assets[index]))
        run.phase = .running
        run.updatedAt = now
        log(.freebuff, "You accepted \(run.assets[index].name) at \(percent(run.assets[index].score ?? 0))%. Locking it.", tone: .good, assetID: run.assets[index].id, now: now)
        save()
        return true
    }

    public mutating func retry(assetID: String, now: Date = Date()) {
        guard let index = run.assets.firstIndex(where: { $0.id == assetID }),
              let seed = run.direction.assets.first(where: { $0.id == assetID }) else { return }
        run.assets[index].form = ForgeBuilder.initialForm(for: seed)
        run.assets[index].materials = ForgeBuilder.buildMaterials(direction: run.direction, seed: seed)
        run.assets[index].attempt = 1
        run.assets[index].status = .queued
        run.assets[index].steps = []
        run.assets[index].review = nil
        run.assets[index].queuedNotes = nil
        run.assets[index].reviews = []
        run.assets[index].score = nil
        run.assets[index].lockedAt = nil
        run.phase = .running
        run.updatedAt = now
        log(.freebuff, "Retrying \(run.assets[index].name) from its first pass. The previous frames stay in the folder.", tone: .warn, assetID: assetID, now: now)
        save()
    }

    // MARK: - Tick

    public mutating func tick(now: Date = Date()) -> ForgeTickOutcome {
        guard run.phase == .running else { return .idle }
        if let index = activeAssetIndex() {
            if run.assets[index].steps.isEmpty {
                run.assets[index].steps = ForgeBuilder.initialSteps(
                    asset: run.assets[index],
                    direction: run.direction
                )
                if run.assets[index].status == .queued {
                    run.assets[index].status = .building
                }
            }
            if let stepIndex = firstActiveStepIndex(assetIndex: index) {
                var asset = run.assets[index]
                var step = asset.steps[stepIndex]
                if step.status == .pending {
                    step.status = .running
                    step.startedAt = now
                    step.progress = 0
                    asset.status = .building
                }
                step.progress = min(1, step.progress + 1 / Double(max(1, step.kind.ticks)))
                var completed = false
                if step.progress >= 1 {
                    step.progress = 1
                    step.status = .done
                    step.finishedAt = now
                    completed = true
                }
                asset.steps[stepIndex] = step
                var review: ForgeReview?
                if completed {
                    var finishedStep = asset.steps[stepIndex]
                    review = ForgeBuilder.finalize(
                        step: &finishedStep,
                        asset: &asset,
                        direction: run.direction,
                        runDirectory: runDirectory,
                        now: now
                    )
                    asset.steps[stepIndex] = finishedStep
                }
                run.assets[index] = asset
                if let review {
                    handle(review: review, assetIndex: index, now: now)
                }
                if completed {
                    handleCompletion(of: step.kind, assetIndex: index, now: now)
                }
                run.revision += 1
                run.updatedAt = now
                // Snapshot on every completed handoff, and about once a second in
                // between, so a quit can lose a few ticks but never a step.
                if completed || run.revision % 24 == 0 {
                    save()
                }
                return ForgeTickOutcome(changed: true, completedStep: completed)
            }
            return .idle
        }
        finish(now: now)
        return ForgeTickOutcome(changed: true, completedStep: true)
    }

    // MARK: - Persistence

    @discardableResult
    public func save() -> Bool {
        do {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            let data = try JSONEncoder().encode(run)
            try data.write(to: stateURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    public static func load(root: URL) -> ForgeRun? {
        let url = root.appendingPathComponent("run.json", isDirectory: false)
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(ForgeRun.self, from: data)
    }
}
