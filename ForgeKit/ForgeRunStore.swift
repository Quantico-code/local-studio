import AppKit
import Combine
import Foundation

public enum ForgeStorage {
    public static func applicationRoot(appName: String) -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent(appName, isDirectory: true)
            .appendingPathComponent("Forge", isDirectory: true)
    }

    public static func temporary() -> URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("Forge-\(UUID().uuidString)", isDirectory: true)
    }
}

/// UI-facing owner of one run. It owns the timer that advances the runner, the
/// selection, the image cache and the editable notes, so the page stays a pure
/// function of this object. Ticking continues while you are on another page.
@MainActor
public final class ForgeRunStore: ObservableObject {
    @Published public private(set) var run: ForgeRun
    @Published public private(set) var isTicking = false
    @Published public var selectedAssetID: String?
    @Published public var selectedCapturePath: String?
    @Published public var guidanceDraft: String = ""
    @Published public private(set) var followActive = true

    public let root: URL
    private var runner: ForgeRunner
    private var tickTask: Task<Void, Never>?
    private var imageCache: [String: NSImage] = [:]
    private var lastReviewID: UUID?

    public init(
        root: URL = ForgeStorage.temporary(),
        directionID: String = ForgeCatalogue.defaultDirection.id,
        restoreSavedRun: Bool = true
    ) {
        self.root = root
        if restoreSavedRun, let saved = ForgeRunner.load(root: root) {
            self.runner = ForgeRunner(run: saved, root: root)
        } else {
            self.runner = ForgeRunner(
                direction: ForgeCatalogue.direction(id: directionID),
                root: root
            )
        }
        self.run = runner.run
        self.selectedAssetID = run.activeAsset?.id ?? run.assets.first?.id
        self.followActive = true
        syncSelection(force: true)
    }

    // MARK: - Derived

    public var selectedAsset: ForgeAsset? {
        guard let selectedAssetID else { return run.assets.first }
        return run.assets.first { $0.id == selectedAssetID } ?? run.assets.first
    }

    public var review: ForgeReview? { selectedAsset?.review }

    public var captures: [ForgeArtifact] {
        guard let asset = selectedAsset else { return [] }
        return asset.steps
            .filter { $0.kind == .captures && $0.status == .done }
            .last?
            .artifacts.filter { $0.kind == .capture } ?? []
    }

    public var selectedCapture: ForgeArtifact? {
        captures.first { $0.path == selectedCapturePath } ?? captures.first
    }

    public var referencePath: String? {
        selectedAsset?.steps
            .last { $0.kind == .concept && $0.status == .done }?
            .artifacts.first { $0.kind == .concept }?
            .path
    }

    public var activeStep: ForgeStep? { selectedAsset?.activeStep }

    public var isRunning: Bool { run.phase == .running }

    public var progressText: String {
        "Round \(run.currentRound) of \(run.direction.roundCount) · \(run.acceptedCount)/\(run.assets.count) locked"
    }

    public var canSendNotes: Bool {
        guard let asset = selectedAsset, let review = asset.review else { return false }
        // The runner sends notes to the active build. A review selected from the
        // queue must not offer an editor whose notes would land on another asset.
        return !isRunning
            && review.verdict == .needsWork
            && asset.status != .accepted
            && asset.id == run.activeAsset?.id
    }

    /// Opens the final OBJ (or any artifact) in Finder, so the model does not end at a label.
    public func reveal(path: String?) {
        guard let path, FileManager.default.fileExists(atPath: path) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    public func revealRunFolder() {
        let directory = root
            .appendingPathComponent("runs", isDirectory: true)
            .appendingPathComponent(run.id.uuidString, isDirectory: true)
        guard FileManager.default.fileExists(atPath: directory.path) else { return }
        NSWorkspace.shared.activateFileViewerSelecting([directory])
    }

    public func image(_ path: String?) -> NSImage? {
        guard let path else { return nil }
        if let cached = imageCache[path] { return cached }
        guard let image = NSImage(contentsOfFile: path) else { return nil }
        if imageCache.count > 160 { imageCache.removeAll() }
        imageCache[path] = image
        return image
    }

    public func select(assetID: String) {
        guard run.assets.contains(where: { $0.id == assetID }) else { return }
        followActive = false
        selectedAssetID = assetID
        let asset = run.assets.first { $0.id == assetID }
        selectedCapturePath = asset?.review?.capturePath ?? asset?.steps
            .last { $0.kind == .captures && $0.status == .done }?
            .artifacts.first { $0.kind == .capture }?
            .path
        lastReviewID = asset?.review?.id
        guidanceDraft = asset?.review?.guidance ?? ""
    }

    public func selectCapture(path: String) {
        selectedCapturePath = path
    }

    public func followActiveAsset() {
        followActive = true
        syncSelection(force: true)
    }

    // MARK: - Control

    public func start() {
        tickTask?.cancel()
        tickTask = nil
        isTicking = false
        runner.start()
        run = runner.run
        syncSelection()
        guard run.phase == .running else { return }
        launchTicker()
    }

    public func pause() {
        tickTask?.cancel()
        tickTask = nil
        isTicking = false
        runner.pause()
        run = runner.run
    }

    /// Advance until the current step finishes, then stop. Useful to inspect one
    /// handoff at a time without racing the automatic loop.
    public func stepOnce() {
        guard !isTicking else { return }
        if run.phase == .idle || run.phase == .paused {
            runner.start()
        }
        for _ in 0..<60 {
            let outcome = runner.tick()
            if outcome.completedStep || runner.isFinished { break }
        }
        runner.pause(logged: false)
        run = runner.run
        syncSelection()
    }

    public func sendNotes(_ text: String? = nil) {
        guard selectedAsset?.id == run.activeAsset?.id else { return }
        let note = text ?? guidanceDraft
        guard runner.sendNotes(note) else { return }
        guidanceDraft = note
        run = runner.run
        launchTicker()
    }

    public func acceptOverride() {
        guard runner.acceptNow() else { return }
        run = runner.run
        syncSelection()
        launchTicker()
    }

    public func retrySelected() {
        guard let asset = selectedAsset else { return }
        tickTask?.cancel()
        tickTask = nil
        isTicking = false
        imageCache.removeAll()
        runner.retry(assetID: asset.id)
        run = runner.run
        followActive = true
        syncSelection(force: true)
        launchTicker()
    }

    public func retryBlocked() {
        guard let blocked = run.assets.first(where: { $0.status == .blocked }) else { return }
        select(assetID: blocked.id)
        retrySelected()
    }

    public func newRun(directionID: String) {
        tickTask?.cancel()
        tickTask = nil
        isTicking = false
        imageCache.removeAll()
        runner = ForgeRunner(
            direction: ForgeCatalogue.direction(id: directionID),
            root: root
        )
        runner.save()
        run = runner.run
        selectedAssetID = run.activeAsset?.id
        selectedCapturePath = nil
        guidanceDraft = ""
        lastReviewID = nil
        followActive = true
        syncSelection(force: true)
    }

    // MARK: - Ticker

    private func launchTicker() {
        guard tickTask == nil else { return }
        guard run.phase == .running else { return }
        isTicking = true
        tickTask = Task { @MainActor [weak self] in
            while !Task.isCancelled {
                do {
                    try await Task.sleep(nanoseconds: 220_000_000)
                } catch {
                    break
                }
                guard let self, !Task.isCancelled else { return }
                if self.advance(by: 2) { break }
            }
            self?.tickTask = nil
            self?.isTicking = false
        }
    }

    /// Returns true when the runner has stopped (complete, blocked or paused).
    private func advance(by steps: Int) -> Bool {
        for _ in 0..<max(1, steps) {
            _ = runner.tick()
        }
        run = runner.run
        syncSelection()
        return runner.isFinished || run.phase != .running
    }

    private func syncSelection(force: Bool = false) {
        if followActive || force {
            if let active = run.activeAsset?.id, active != selectedAssetID || force {
                selectedAssetID = active
            }
        }
        if selectedAssetID == nil {
            selectedAssetID = run.activeAsset?.id ?? run.assets.first?.id
        }
        guard let asset = selectedAsset else {
            selectedCapturePath = nil
            guidanceDraft = ""
            lastReviewID = nil
            return
        }
        if force {
            selectedCapturePath = asset.review?.capturePath
                ?? asset.steps.last { $0.kind == .captures && $0.status == .done }?
                    .artifacts.first { $0.kind == .capture }?.path
        }
        if let review = asset.review, review.id != lastReviewID {
            lastReviewID = review.id
            selectedCapturePath = review.capturePath ?? selectedCapturePath
            guidanceDraft = review.guidance
        } else if selectedCapturePath == nil {
            selectedCapturePath = asset.review?.capturePath
                ?? asset.steps.last { $0.kind == .captures && $0.status == .done }?
                    .artifacts.first { $0.kind == .capture }?.path
        }
        if guidanceDraft.isEmpty, let review = asset.review {
            guidanceDraft = review.guidance
        }
    }
}
