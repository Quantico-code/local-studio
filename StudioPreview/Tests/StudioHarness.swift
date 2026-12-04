import Darwin
import Foundation

/// Headless checks for the preview shell's local state. It compiles the same
/// sources as the app (minus App.swift) and drives the simulations directly, so
/// timer, search and navigation logic is checked even when the UI cannot launch.
@main
struct StudioHarness {
    static func main() {
        var failures = 0
        func check(_ condition: @autoclosure () -> Bool, _ name: String) {
            if condition() {
                print("PASS  \(name)")
            } else {
                failures += 1
                print("FAIL  \(name)")
            }
        }

        setbuf(stdout, nil)
        let f = FeatureStore.shared

        // Knowledge: indexed-only search and imported section citations.
        f.knowledgeQuery = "Twelve references"
        check(f.knowledgeHits().isEmpty, "unindexed Reference board is not searchable")
        f.knowledgeQuery = "standing at the edge"
        check(!f.knowledgeHits().isEmpty, "indexed sample document is searchable")

        let importURL = URL(fileURLWithPath: NSTemporaryDirectory() + "ls-harness-doc.md")
        try? "# Harness\n\nFirst paragraph here.\n\nSecond paragraph here.".write(
            to: importURL,
            atomically: true,
            encoding: .utf8
        )
        f.importDocument(from: importURL)
        let imported = f.documents.first { $0.name == "ls-harness-doc.md" }
        check(imported != nil, "knowledge import creates a document")
        check(imported?.pages == 1, "imported file uses one honest page")
        check(imported?.chunks.allSatisfy { $0.page == 1 } == true, "imported chunks cite page 1")
        f.knowledgeQuery = "Second paragraph"
        check(f.knowledgeHits().isEmpty, "new import is not searchable before indexing")
        f.reindex()
        RunLoop.main.run(until: Date().addingTimeInterval(2.2))
        let reindexed = f.documents.first { $0.name == "ls-harness-doc.md" }
        check(reindexed?.indexed == true, "reindex completes")
        check(!f.knowledgeHits().isEmpty, "import is searchable after reindex")

        // Browser: only local home and HTTP(S) addresses may be navigated.
        let home = f.browserAddress
        f.navigateBrowser(to: "file:///etc/passwd")
        check(f.browserAddress == home, "file URL is refused")
        f.navigateBrowser(to: "javascript:alert(1)")
        check(f.browserAddress == home, "javascript URL is refused")
        f.navigateBrowser(to: "example.com")
        check(f.browserAddress.hasPrefix("https://example.com"), "bare host becomes https")

        // Image: timer completion appends a labelled sample and keeps the prompt settings.
        let imageCount = f.images.count
        f.imagePrompt = "Harness still"
        f.imageNegative = "blur"
        f.imageAspect = "1:1"
        f.generateImage()
        RunLoop.main.run(until: Date().addingTimeInterval(2.7))
        check(f.images.count == imageCount + 1, "image simulation completes")
        check(f.images.first?.negative == "blur", "image stores the negative prompt")
        check(f.images.first?.aspect == "1:1", "image stores the chosen aspect")
        check(!f.imageRunning, "image timer stops after completion")
        check(f.imageGenerationSeconds.count == 1, "image duration is recorded for charts")

        // Video: timer completion appends a storyboard project.
        let videoCount = f.videos.count
        f.videoPrompt = "Harness shot"
        f.generateVideo()
        RunLoop.main.run(until: Date().addingTimeInterval(3.4))
        check(f.videos.count == videoCount + 1, "video simulation completes")
        check(f.videos.first?.frames.count == 4, "video has four storyboard frames")
        check(!f.videoRunning, "video timer stops after completion")

        // Missions: run → approval gate → approve → pause, then add/reset.
        guard let sample = f.missions.first else {
            print("FAIL  sample mission is missing")
            exit(1)
        }
        f.selectMission(sample.id)
        RunLoop.main.run(until: Date().addingTimeInterval(1.5))
        check(f.missions[0].state == .waiting, "mission stops at the approval gate")
        check(f.missions[0].steps.contains { $0.status == .blocking }, "gate is a blocking step")
        check(f.missionApprovalPending, "selected gated mission shows the approval banner")
        f.approveMission()
        check(f.missions[0].state == .running, "approval resumes the mission")
        f.pauseMission()
        check(f.missions[0].state == .paused, "pause marks the mission paused")

        f.addMission(title: "Harness mission", goal: "Check reset")
        guard let added = f.missions.first else {
            print("FAIL  added mission is missing")
            exit(1)
        }
        check(added.state == .ready, "new mission starts ready")
        check(!f.missionApprovalPending, "ready mission has no approval banner")
        f.resetMission()
        let reset = f.missions[0]
        check(reset.steps.filter { $0.status == .done }.isEmpty, "reset does not invent Done steps")
        check(reset.steps.first?.status == .running, "reset starts at the first step")

        // A reset of the selected mission must not invalidate another plan's timer.
        f.selectMission(sample.id)
        f.startMission()
        let doneBefore = f.missions.first { $0.id == sample.id }?.steps.filter { $0.status == .done }.count ?? 0
        f.addMission(title: "Other mission", goal: "Timer ownership")
        guard let sampleIndex = f.missions.firstIndex(where: { $0.id == sample.id }) else {
            print("FAIL  sample mission lost")
            exit(1)
        }
        f.resetMission()
        check(f.missions[sampleIndex].state == .running, "reset leaves another running mission running")
        RunLoop.main.run(until: Date().addingTimeInterval(1.3))
        let doneAfter = f.missions[sampleIndex].steps.filter { $0.status == .done }.count
        check(doneAfter > doneBefore, "background mission keeps advancing after another reset")
        f.selectMission(sample.id)
        f.pauseMission()

        // Connectors: adding a definition is read-handshake-only.
        let connectorCount = f.connectors.count
        f.addConnector(name: "Harness connector", summary: "")
        check(f.connectors.count == connectorCount + 1, "connector definition is added")
        check(f.connectors.last?.tools.first { $0.name == "handshake" }?.allowed == true, "read handshake is allowed")
        check(f.connectors.last?.tools.first { $0.name == "run_tool" }?.allowed == false, "execute tool stays blocked")

        // 3D: the shared blockout is the one the export describes.
        check(RidgeBlockout.vertexCount == 357, "blockout vertex count")
        check(RidgeBlockout.triangleCount == 640, "blockout triangle count")

        // Telemetry: the GPU parser is deterministic; a live read may be nil on
        // a host without an accelerator and must never be outside 0...100.
        check(TelemetryStore.gpuValue(from: "\"Device Utilization %\"=42 \"Device Unit 0 Utilization %\"=42") == 42, "GPU parser reads utilization")
        if let gpu = TelemetryStore.readGPUUtilization() {
            check(gpu >= 0 && gpu <= 100, "live GPU reading is a percentage")
        }

        // Markdown: every block type used by the sample replies survives parsing.
        let markdown = """
        Intro paragraph.

        - **Bold** bullet
        - second

        1. first
        2. second

        ```swift
        let x = 1
        ```

        | Figure | Meaning |
        | --- | --- |
        | Download | what lands |
        | Resident | memory |
        """
        let blocks = MarkdownParser.blocks(from: markdown)
        check(blocks.count == 7, "markdown keeps one block per construct")
        check(blocks.first == .paragraph("Intro paragraph."), "markdown keeps paragraphs")
        check(blocks.filter { if case .bullet = $0 { return true } else { return false } }.count == 2,
              "markdown keeps bullet items")
        check(blocks.contains(.ordered(marker: "2.", text: "second")), "markdown keeps ordered items")
        check(blocks.contains(.code("let x = 1")), "markdown keeps fenced code")
        check(blocks.contains(.table(
            header: ["Figure", "Meaning"],
            rows: [["Download", "what lands"], ["Resident", "memory"]]
        )), "markdown keeps tables")

        // Xenon bridge result decoding and token-speed arithmetic.
        let xenonJSON = """
        {"ok": true, "prompt": "expanded", "tokens": 42, "token_seconds": 0.5,
         "image_seconds": 2.0, "mesh_seconds": 3.0, "total_seconds": 6.0,
         "image_path": "/tmp/a.png", "glb_path": "/tmp/a.glb",
         "image_bytes": 100, "glb_bytes": 200}
        """
        if let data = xenonJSON.data(using: .utf8),
           let payload = try? JSONDecoder().decode(XenonBridgePayload.self, from: data) {
            let metrics = XenonMetrics(
                prompt: payload.prompt ?? "",
                tokens: payload.tokens,
                tokenSeconds: payload.tokenSeconds,
                imageSeconds: payload.imageSeconds,
                meshSeconds: payload.meshSeconds,
                totalSeconds: payload.totalSeconds ?? 0,
                imagePath: payload.imagePath,
                glbPath: payload.glbPath,
                imageBytes: payload.imageBytes ?? 0,
                glbBytes: payload.glbBytes ?? 0
            )
            check(metrics.tokensPerSecond == 84, "Xenon token speed is computed")
            check(metrics.imageSummary == "2.0s", "Xenon image stage is formatted")
        } else {
            print("FAIL  Xenon bridge JSON decodes")
            failures += 1
        }

        print(failures == 0 ? "HARNESS PASS" : "HARNESS FAILURES: \(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
