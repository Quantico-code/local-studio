import Foundation

/// Exercises the UI-facing store, not just the runner: pause with a critique running,
/// edit the notes, send them, and prove the run does not queue a second critique or a
/// second revision. This is the path a person takes in the Forge page.
@main
struct ForgeStoreProbe {
    @MainActor
    static func main() {
        var failures = 0
        func check(_ condition: Bool, _ name: String) {
            if condition {
                print("PASS  \(name)")
            } else {
                failures += 1
                print("FAIL  \(name)")
            }
        }

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("forge-store-probe-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: root) }

        let store = ForgeRunStore(root: root, restoreSavedRun: false)
        check(store.run.phase == .idle, "store starts idle")
        check(store.run.assets.count == 4, "store queues four assets")

        var steps = 0
        while steps < 60, store.run.assets.first?.review == nil {
            store.stepOnce()
            steps += 1
        }
        guard let firstReview = store.run.assets.first?.review else {
            print("FAIL  the first asset never reached a review")
            exit(1)
        }
        check(firstReview.verdict == .needsWork, "the first review needs work")
        check(ForgeRunner.load(root: root)?.phase == .paused, "the pause after a step is written to disk")
        check(store.canSendNotes, "notes are editable while paused at a review")

        func stepCount(_ kind: ForgeStepKind) -> Int {
            store.run.assets.first?.steps.filter { $0.kind == kind }.count ?? 0
        }

        // Start the ticker and catch the critique before it finishes. Its whole window
        // is about a third of a second, so poll faster than the store's 220 ms wake.
        store.start()
        var sawRunningCritique = false
        let catchDeadline = Date().addingTimeInterval(5)
        while Date() < catchDeadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            if store.run.assets.first?.steps.contains(where: {
                $0.kind == .critique && $0.status == .running
            }) == true {
                sawRunningCritique = true
                break
            }
        }
        store.pause()
        check(sawRunningCritique, "the critique was running when the run was paused")
        check(!store.isRunning, "the store is paused")
        if let running = store.run.assets.first?.steps.first(where: { $0.status == .running }) {
            check(running.status == .running, "a paused step keeps its frozen progress")
        } else {
            check(false, "a paused step keeps its frozen progress")
        }

        let critiquesBefore = stepCount(.critique)
        let revisesBefore = stepCount(.revise)
        let attemptBefore = store.run.assets.first?.attempt ?? 0
        store.guidanceDraft = "Keep the base narrow and sharpen the trim edge."
        store.sendNotes()
        check(store.isRunning, "sending notes resumes the run")
        check(stepCount(.critique) == critiquesBefore, "notes replace the running critique instead of appending one")
        check(stepCount(.revise) == revisesBefore, "notes do not append a second revision")
        let critique = store.run.assets.first?.steps.first { $0.kind == .critique }
        check(critique?.status == .pending, "the critique is queued again")
        check(critique?.artifacts.contains { $0.kind == .note } == true, "the edited notes are attached")
        check(critique?.detail.contains("Keep the base narrow") == true, "the critique carries the edited text")

        // Let the queued critique and revision finish, then stop the ticker.
        let reviseDeadline = Date().addingTimeInterval(10)
        while Date() < reviseDeadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            if (store.run.assets.first?.attempt ?? 0) > attemptBefore { break }
        }
        store.pause()
        check(
            (store.run.assets.first?.attempt ?? 0) == attemptBefore + 1,
            "the edited critique advanced exactly one attempt"
        )
        check(stepCount(.critique) == critiquesBefore, "the run still has one critique for this pass")
        check(stepCount(.revise) == revisesBefore, "the run still has one revision for this pass")
        check(ForgeRunner.load(root: root)?.assets.count == 4, "the edited run reloads from disk")

        // Pausing during the *next* build must not resurrect the previous critique.
        store.start()
        let buildDeadline = Date().addingTimeInterval(6)
        while Date() < buildDeadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.02))
            if let asset = store.run.assets.first,
               asset.attempt == 2,
               asset.steps.contains(where: { $0.status == .running }) { break }
        }
        store.pause()
        check(store.run.assets.first?.attempt == 2, "the second build is in flight")
        let previousCritique = store.run.assets.first?.steps.last { $0.kind == .critique }
        check(previousCritique?.status == .done, "the previous critique is done before the notes are sent")
        let critiqueCount = stepCount(.critique)
        let reviseCount = stepCount(.revise)
        store.guidanceDraft = "Second note: keep the foot narrow."
        store.sendNotes()
        check(store.run.assets.first?.queuedNotes == "Second note: keep the foot narrow.",
              "notes sent during a rebuild are held")
        check(stepCount(.critique) == critiqueCount, "mid-rebuild notes do not add a critique")
        check(stepCount(.revise) == reviseCount, "mid-rebuild notes do not add a revision")
        check(store.run.assets.first?.steps.last { $0.kind == .critique }?.status == .done,
              "the old critique stays done instead of being resurrected")
        check(store.run.assets.first?.status == .building,
              "held notes leave the in-flight rebuild marked as building")
        check(store.isRunning, "sending mid-rebuild notes resumes the paused build")

        let settleDeadline = Date().addingTimeInterval(25)
        while Date() < settleDeadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            if store.run.assets.first?.queuedNotes == nil { break }
        }
        store.pause()
        check(store.run.assets.first?.queuedNotes == nil, "the next review consumes or retires held notes")

        // The review panel's manual override, exercised without clicking.
        let acceptRoot = root.appendingPathComponent("accept", isDirectory: true)
        let acceptStore = ForgeRunStore(root: acceptRoot, restoreSavedRun: false)
        var acceptSteps = 0
        while acceptSteps < 60, acceptStore.run.assets.first?.review == nil {
            acceptStore.stepOnce()
            acceptSteps += 1
        }
        if acceptStore.run.assets.first?.review == nil {
            check(false, "the accept probe reaches a review")
        } else {
            acceptStore.acceptOverride()
            let acceptDeadline = Date().addingTimeInterval(5)
            while Date() < acceptDeadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.02))
                if acceptStore.run.assets.first?.status == .accepted { break }
            }
            check(acceptStore.run.assets.first?.status == .accepted, "accepting an asset locks it")
            acceptStore.pause()
        }

        print(failures == 0 ? "PASS  forge store: paused-notes path" : "FAIL  forge store: \(failures) failure(s)")
        exit(failures == 0 ? 0 : 1)
    }
}
