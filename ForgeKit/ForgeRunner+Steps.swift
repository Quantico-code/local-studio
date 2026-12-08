import Foundation

extension ForgeRunner {


    mutating func handle(review: ForgeReview, assetIndex: Int, now: Date) {
        var review = review
        let heldNotes = run.assets[assetIndex].queuedNotes
        if review.verdict == .needsWork, let heldNotes {
            review.guidance = heldNotes
        }
        run.assets[assetIndex].review = review
        run.assets[assetIndex].reviews.append(review)
        run.assets[assetIndex].score = review.score
        let name = run.assets[assetIndex].name
        switch review.verdict {
        case .accepted:
            if run.assets[assetIndex].status != .accepted {
                run.assets[assetIndex].status = .review
                if !run.assets[assetIndex].steps.contains(where: { $0.kind == .lock && !$0.status.isTerminal }) {
                    run.assets[assetIndex].steps.append(ForgeBuilder.lockStep(for: run.assets[assetIndex]))
                }
                log(
                    .freebuff,
                    "\(name): \(percent(review.score))% against the sheet. \(review.findings.isEmpty ? "No notes." : "\(review.findings.count) minor note(s).") Locking it.",
                    tone: .good,
                    assetID: run.assets[assetIndex].id,
                    now: now
                )
                if heldNotes != nil {
                    log(.freebuff, "Your held notes were not needed; the capture matched.", tone: .good, assetID: run.assets[assetIndex].id, now: now)
                }
            }
        case .needsWork:
            run.assets[assetIndex].status = .needsWork
            if !run.assets[assetIndex].steps.contains(where: { $0.kind == .critique && !$0.status.isTerminal }) {
                run.assets[assetIndex].steps.append(ForgeBuilder.critiqueStep(for: review))
                run.assets[assetIndex].steps.append(ForgeBuilder.reviseStep(for: review))
            }
            log(
                .freebuff,
                "\(name): \(percent(review.score))% — sending \(review.findings.count) note(s) to Qwen 4.",
                tone: .warn,
                assetID: run.assets[assetIndex].id,
                now: now
            )
        case .blocked:
            run.assets[assetIndex].status = .review
            if !run.assets[assetIndex].steps.contains(where: { $0.kind == .blocked && !$0.status.isTerminal }) {
                run.assets[assetIndex].steps.append(ForgeBuilder.blockedStep(for: run.assets[assetIndex]))
            }
            log(
                .freebuff,
                "\(name) needs you: \(percent(review.score))% after \(run.assets[assetIndex].attempt) attempt(s).",
                tone: .warn,
                assetID: run.assets[assetIndex].id,
                now: now
            )
        }
        run.assets[assetIndex].queuedNotes = nil
    }

    mutating func handleCompletion(of kind: ForgeStepKind, assetIndex: Int, now: Date) {
        var asset = run.assets[assetIndex]
        switch kind {
        case .revise:
            asset.attempt += 1
            asset.status = .building
            let newSteps = ForgeBuilder.revisionSteps(asset: asset, attempt: asset.attempt)
            asset.steps.append(contentsOf: newSteps)
            log(
                .qwen,
                "\(asset.name): revision \(asset.attempt) queued with \(asset.form.facets) facets and a \(String(format: "%.2f", asset.form.baseWidth)) m base.",
                assetID: asset.id,
                now: now
            )
        case .lock:
            asset.status = .accepted
            asset.lockedAt = now
            log(
                .freebuff,
                "Locked \(asset.name) at \(percent(asset.score ?? 0))%. \(nextAssetSentence(after: assetIndex))",
                tone: .good,
                assetID: asset.id,
                now: now
            )
            if !run.assets.contains(where: { $0.round == asset.round && !$0.status.isTerminal }),
               run.assets.contains(where: { $0.round > asset.round }) {
                log(.freebuff, "Round \(asset.round) is complete and signed off. Starting round \(asset.round + 1).", tone: .good, now: now)
            }
        case .blocked:
            asset.status = .blocked
            log(.freebuff, "\(asset.name) is held for you; the rest of the queue keeps going.", tone: .warn, assetID: asset.id, now: now)
        case .critique:
            asset.status = .needsWork
        default:
            break
        }
        run.assets[assetIndex] = asset
        if !run.assets.contains(where: { !$0.status.isTerminal }) {
            finish(now: now)
        }
    }

    private func nextAssetSentence(after assetIndex: Int) -> String {
        guard let next = run.assets.first(where: { !$0.status.isTerminal }) else {
            return "That was the last asset."
        }
        return "\(next.name) is next."
    }

    mutating func finish(now: Date) {
        let accepted = run.assets.filter { $0.status == .accepted }
        let blocked = run.assets.contains { $0.status == .blocked }
        let heroPaths = accepted.compactMap { $0.acceptedHero?.path }
        var summaryPath: String?
        if let sheet = ForgeRender.contactSheet(paths: heroPaths) {
            let path = runDirectory.appendingPathComponent("contact-sheet.png")
            if ForgeRender.writePNG(sheet, to: path) {
                summaryPath = path.path
            }
        }
        run.summaryPath = summaryPath
        run.summaryCaption = "\(accepted.count)/\(run.assets.count) assets locked"
            + (run.averageScore.map { " · mean match \(percent($0))%" } ?? "")
        if blocked {
            run.phase = .blocked
            log(.freebuff, "Run stopped with \(run.assets.filter { $0.status == .blocked }.count) asset(s) waiting for you. The rest are locked.", tone: .warn, now: now)
        } else {
            run.phase = .complete
            log(
                .freebuff,
                "Run complete. \(accepted.count)/\(run.assets.count) assets locked across \(run.direction.roundCount) rounds\(summaryPath == nil ? "" : "; contact sheet written") .",
                tone: .good,
                now: now
            )
        }
        run.updatedAt = now
        save()
    }

    mutating func log(
        _ actor: ForgeActor,
        _ message: String,
        tone: ForgeLogTone = .info,
        assetID: String? = nil,
        now: Date = Date()
    ) {
        run.log.append(ForgeLogEntry(date: now, actor: actor, message: message, tone: tone, assetID: assetID))
        if run.log.count > 320 {
            run.log.removeFirst(run.log.count - 320)
        }
    }

    func activeAssetIndex() -> Int? {
        if let index = run.assets.firstIndex(where: { asset in
            !asset.status.isTerminal && asset.steps.contains { !$0.status.isTerminal }
        }) {
            return index
        }
        return run.assets.firstIndex { !$0.status.isTerminal }
    }

    func firstActiveStepIndex(assetIndex: Int) -> Int? {
        let steps = run.assets[assetIndex].steps
        if let running = steps.firstIndex(where: { $0.status == .running }) { return running }
        return steps.firstIndex { $0.status == .pending }
    }

    func percent(_ value: Double) -> Int {
        Int((ForgeMath.clamp(value) * 100).rounded())
}
}
