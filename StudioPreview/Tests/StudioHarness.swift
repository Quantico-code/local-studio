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

        // Harness formats: each request is encoded in the harness's own shape.
        if let data = try? HarnessFormats.ollamaChatBody(
            model: "qwen3:4b",
            messages: [ChatTurn(role: "user", content: "Hello")],
            keepAlive: "15m"
        ), let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            check(object["model"] as? String == "qwen3:4b", "Ollama body carries the model tag")
            check(object["stream"] as? Bool == true, "Ollama body asks for NDJSON streaming")
            check(object["keep_alive"] as? String == "15m", "Ollama body keeps the model warm")
            let messages = object["messages"] as? [[String: Any]]
            check(messages?.first?["content"] as? String == "Hello", "Ollama body carries chat turns")
            let options = object["options"] as? [String: Any]
            check(options?["num_ctx"] as? Int == 8192, "Ollama body sets a real context window")
        } else {
            print("FAIL  Ollama request encodes")
            failures += 1
        }

        if let data = try? HarnessFormats.ollamaKeepAliveBody(model: "qwen3:4b", keepAlive: -1),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            check(object["keep_alive"] as? Int == -1, "load pins the model in RAM indefinitely")
        } else {
            print("FAIL  Ollama load request encodes")
            failures += 1
        }

        if let preset = HarnessPreset.find("strata") {
            check(HarnessFormats.chatEndpoint(preset: preset, base: "http://127.0.0.1:8080")?.absoluteString
                  == "http://127.0.0.1:8080/v1/chat/completions", "Strata uses OpenAI chat completions")
        }
        if let preset = HarnessPreset.find("deepseek") {
            check(HarnessFormats.chatEndpoint(preset: preset, base: "https://api.deepseek.com")?.absoluteString
                  == "https://api.deepseek.com/chat/completions", "DeepSeek uses its documented chat path")
        }
        if let preset = HarnessPreset.find("ollama") {
            check(HarnessFormats.chatEndpoint(preset: preset, base: "http://127.0.0.1:11434")?.absoluteString
                  == "http://127.0.0.1:11434/api/chat", "Ollama uses its native chat API")
        }

        let ollamaChunk = """
        {"model":"qwen3:4b","message":{"role":"assistant","content":"Hi"},"done":false}
        """
        check(HarnessFormats.parseOllamaLine(ollamaChunk) == [.text("Hi")], "Ollama NDJSON yields a text delta")
        let ollamaFinal = """
        {"model":"qwen3:4b","message":{"role":"assistant","content":""},"done":true,"eval_count":18,"eval_duration":52479709,"prompt_eval_count":11}
        """
        let finalEvents = HarnessFormats.parseOllamaLine(ollamaFinal)
        check(finalEvents.contains(.usage(tokens: 18, seconds: 0.052479709, promptTokens: 11)),
              "Ollama final chunk exposes real token metrics")
        check(finalEvents.contains(.done), "Ollama final chunk closes the stream")

        let openAILine = "data: {\"choices\":[{\"delta\":{\"content\":\"Hello\"},\"finish_reason\":null}]}"
        check(HarnessFormats.parseOpenAILine(openAILine) == [.text("Hello")], "OpenAI SSE yields a delta")
        check(HarnessFormats.parseOpenAILine("data: [DONE]") == [.done], "OpenAI SSE terminates on DONE")

        let piLine = """
        {"type":"message_update","assistantMessageEvent":{"type":"text_delta","delta":"Hel"}}
        """
        check(HarnessFormats.parsePiLine(piLine) == [.text("Hel")], "Pi JSONL yields text deltas")
        let piFinal = """
        {"type":"message_end","message":{"role":"assistant","content":[{"type":"text","text":"Hello"}]}}
        """
        check(HarnessFormats.parsePiLine(piFinal) == [.finalText("Hello")], "Pi final message is a fallback")
        check(HarnessFormats.parseDshLine("{\"type\":\"text\",\"text\":\"Done\"}") == [.text("Done")],
              "DeepSeek Harness NDJSON yields text")

        if let pi = HarnessPreset.find("pi") {
            let args = HarnessFormats.cliArguments(preset: pi, prompt: "Review this", model: "qwen3:4b")
            check(args.contains("--mode") && args.contains("json"), "Pi runs in JSONL mode")
            check(args.last == "Review this", "Pi receives the prompt as one argument")
        }
        if let dsh = HarnessPreset.find("deepseek-harness") {
            let args = HarnessFormats.cliArguments(preset: dsh, prompt: "Fix it", model: "")
            check(args.prefix(3) == ["--profile", "headless", "--json"], "DSH uses its headless profile")
            check(!dsh.acceptsPromptModel, "DSH hides the unused model field")
        }
        if let omp = HarnessPreset.find("omp") {
            check(omp.acceptsPromptModel, "oh-my-pi accepts a provider/model selector")
            let args = HarnessFormats.cliArguments(preset: omp, prompt: "Hi", model: "ollama/qwen3:4b")
            check(args.contains("--model") && args.contains("ollama/qwen3:4b"),
                  "oh-my-pi receives its model flag before the prompt")
            check(args.last == "Hi" && args.contains("-p"), "oh-my-pi runs one-shot print mode")
        }

        // CLI transport: stream NDJSON from a real child process, not just a parser.
        let fixturePath = NSTemporaryDirectory() + "hearth-cli-fixture.sh"
        try? "#!/bin/sh\nprintf '%s\\n' '{\"type\":\"text\",\"text\":\"Hello\"}'\nprintf '%s\\n' '{\"type\":\"text\",\"text\":\" world\"}'\n"
            .write(toFile: fixturePath, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: fixturePath)
        var cliText = ""
        var cliDone = false
        var cliFailure: String?
        let cliRun = HarnessCLIRun(
            executable: fixturePath,
            arguments: [],
            environment: ProcessInfo.processInfo.environment,
            workingDirectory: NSTemporaryDirectory(),
            parseLines: true,
            parser: HarnessFormats.parseDshLine,
            onEvents: { events in
                for event in events {
                    if case .text(let text) = event { cliText += text }
                }
            },
            onFailure: { cliFailure = $0 },
            onComplete: { cliDone = true }
        )
        do {
            try cliRun.start()
        } catch {
            cliFailure = error.localizedDescription
        }
        let cliDeadline = Date().addingTimeInterval(2)
        while !cliDone && cliFailure == nil && Date() < cliDeadline {
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
        }
        check(cliText == "Hello world", "CLI transport streams child-process NDJSON")
        check(cliDone && cliFailure == nil, "CLI transport completes cleanly")
        try? FileManager.default.removeItem(atPath: fixturePath)
        if let custom = HarnessPreset.find("custom") {
            check(custom.needsKey, "custom endpoint offers a bearer token field")
            check(!custom.requiresKey, "custom endpoint keeps its bearer token optional")
        }
        check(HarnessFormats.bearerHeaders(apiKey: "secret")["Authorization"] == "Bearer secret",
              "custom bearer token produces an Authorization header")
        check(HarnessFormats.bearerHeaders(apiKey: nil).isEmpty,
              "absent custom token sends no Authorization header")
        let cliPath = HarnessStore.cliPath(existing: "/usr/bin:/bin")
        check(cliPath.hasSuffix("/usr/bin:/bin"), "CLI harnesses keep the inherited PATH")
        check(HarnessStore.executableFolders.contains { $0.hasSuffix(".local/bin") },
              "CLI harnesses see the user binary folder")
        check(HarnessStore.executableFolders.contains { $0.hasSuffix("pi-node/current/bin") },
              "CLI harnesses see the Node.js pi installed")

        let tagsJSON = """
        {"models":[{"name":"qwen3:4b","model":"qwen3:4b","size":2497293931,
        "modified_at":"2026-11-21T12:51:17Z","details":{"family":"qwen3","parameter_size":"4.0B","quantization_level":"Q4_K_M"}}]}
        """
        if let data = tagsJSON.data(using: .utf8) {
            let models = HarnessFormats.parseOllamaTags(data)
            check(models.count == 1, "Ollama tags decode")
            check(models.first?.name == "qwen3:4b", "Ollama tag keeps its name")
            check(models.first?.quantization == "Q4_K_M", "Ollama tag keeps its quantisation")
        }
        let psJSON = """
        {"models":[{"name":"qwen3:4b","size":2497293931,"size_vram":2497293931,"expires_at":"2026-12-04T20:00:00Z"}]}
        """
        if let data = psJSON.data(using: .utf8) {
            let loaded = HarnessFormats.parseOllamaPS(data)
            check(loaded.first?.sizeVRAM == 2497293931, "Ollama loaded model reports resident bytes")
        }

        // Model catalogue: official links, unique ids and full Qwen coverage.
        check(ModelCatalog.all.count >= 45, "model catalogue is broad")
        check(ModelCatalog.all.filter { $0.family == .qwen }.count >= 25, "Qwen family is well covered")
        check(ModelCatalog.all.filter { $0.family == .major }.count >= 18, "major open models are covered")
        check(Set(ModelCatalog.all.map(\.id)).count == ModelCatalog.all.count, "catalogue ids are unique")
        check(ModelCatalog.all.allSatisfy { $0.url.scheme == "https" && $0.repo.contains("/") },
              "every catalogue entry has an official https repo")
        check(ModelCatalog.featured?.repo == "Qwen/Qwen4-35B-A3B", "Qwen4-35B-A3B is featured with the official repo")
        check(ModelCatalog.featured?.ollamaTag == "qwen4:35b-a3b", "Qwen4 has an Ollama tag")

        // Context budget: auto grows the window with the chat instead of reserving one large window.
        check(ContextBudget.estimateTokens("") == 1, "empty text still costs one token")
        let latinEstimate = ContextBudget.estimateTokens(String(repeating: "a", count: 400))
        check(latinEstimate >= 100 && latinEstimate <= 120, "latin text estimates near four characters per token")
        check(ContextBudget.estimateTokens(String(repeating: "模", count: 40)) >= 40,
              "wide characters cost at least one token each")
        check(ContextBudget.window(required: 100, ceiling: 32_768) == 2_048, "short chat reserves the smallest window")
        check(ContextBudget.window(required: 2_000, ceiling: 32_768) == 4_096, "a 2k prompt reserves 4k")
        check(ContextBudget.window(required: 4_000, ceiling: 32_768) == 6_144, "a 4k prompt reserves 6k")
        check(ContextBudget.window(required: 100_000, ceiling: 32_768) == 32_768, "auto never exceeds the ceiling")
        check(ContextBudget.window(required: 100_000, ceiling: 5_000) == 4_096,
              "a ceiling between steps uses the step below it")
        check(ContextBudget.window(required: 20_000, ceiling: 32_768) > ContextBudget.window(required: 2_000, ceiling: 32_768),
              "the auto window grows with the prompt")
        check(ContextBudget.window(required: 0, ceiling: 32_768) == 2_048, "an empty chat starts at the floor")
        check(ContextBudget.label(512) == "512", "small windows stay exact")
        check(ContextBudget.label(8_192) == "8k", "window labels are compact")
        check(ContextBudget.label(1_048_576) == "1M", "million-token labels are compact")
        check(ContextBudget.overflows(required: 40_000, window: 32_768), "overflow is reported, not silent")
        check(!ContextBudget.overflows(required: 1_000, window: 2_048), "short prompts do not overflow")
        let tight = ContextBudget.window(required: 6_000, ceiling: 8_192)
        check(ContextBudget.overflows(required: 6_000, window: tight),
              "a capped window still reports the overflow")
        check(ContextBudget.summary(required: 6_000, window: tight) == "8k · 0 headroom",
              "the headroom line uses the same reserve as the warning")
        check(ContextBudget.calibrate(1, actual: 200, estimated: 100) > 1, "a low estimate raises the calibration")
        check(ContextBudget.calibrate(1, actual: 50, estimated: 100) < 1, "a high estimate lowers the calibration")
        let hi = [ChatTurn(role: "user", content: "Hi")]
        let longChat = [ChatTurn(role: "user", content: String(repeating: "context ", count: 500))]
        check(ContextBudget.estimate(messages: longChat) > ContextBudget.estimate(messages: hi),
              "the estimate grows with the conversation")
        check(ContextBudget.estimate(messages: hi, calibration: 2) > ContextBudget.estimate(messages: hi),
              "calibration scales the estimate")
        check(ModelCatalog.contextTokens("1M") == 1_048_576, "model card windows parse")
        check(ModelCatalog.contextTokens("256K → 1M") == 1_048_576, "ranged model card windows use the maximum")
        check(ModelCatalog.advertisedContext(ollamaTag: "qwen4:35b-a3b") == 1_048_576,
              "the featured model advertises its window")

        // The store honours both modes for the harness that takes num_ctx.
        let contextStore = HarnessStore()
        let savedMode = contextStore.contextMode
        let savedCeiling = contextStore.contextCeiling
        if let ollama = HarnessPreset.find("ollama") {
            contextStore.contextMode = .auto
            contextStore.contextCeiling = 32_768
            let small = contextStore.planContext(for: hi, preset: ollama)
            let large = contextStore.planContext(for: longChat, preset: ollama)
            check(small == 2_048, "auto context starts at the smallest window")
            check(large > small, "auto context grows the reserved window")
            contextStore.contextMode = .fixed
            check(contextStore.planContext(for: hi, preset: ollama) == 32_768,
                  "fixed context always reserves the ceiling")
            contextStore.contextMode = .auto
            check(contextStore.planContext(for: hi, preset: ollama) == 2_048,
                  "switching back to auto shrinks a short chat")
        }
        if let strata = HarnessPreset.find("strata") {
            check(contextStore.planContext(for: longChat, preset: strata) == 0,
                  "servers that own their window report no size")
            check(contextStore.contextCeiling(for: strata) == 0,
                  "servers that own their window have no ceiling to size")
        }
        contextStore.contextMode = savedMode
        contextStore.contextCeiling = savedCeiling

        // The ceiling never exceeds the window the model card advertises.
        check(ContextBudget.capped(ceiling: 524_288, advertised: 1_048_576) == 524_288,
              "a ceiling under the model card is kept")
        check(ContextBudget.capped(ceiling: 2_097_152, advertised: 1_048_576) == 1_048_576,
              "the model card caps a larger ceiling")
        check(ContextBudget.capped(ceiling: 524_288, advertised: nil) == 524_288,
              "an unknown model keeps the chosen ceiling")
        check(ContextBudget.capped(ceiling: 0, advertised: 8_192) == 0,
              "a route Hearth does not size stays unsized")

        // Usage a CLI harness reports is measured, not guessed.
        let dshStep = HarnessFormats.parseDshLine(
            "{\"type\":\"status\",\"phase\":\"step_end\",\"usage\":{\"inputTokens\":4096,\"outputTokens\":7}}"
        )
        if case .usage(let tokens, _, let promptTokens)? = dshStep.first {
            check(tokens == 7 && promptTokens == 4096, "dsh's finished step reports measured usage")
        } else {
            check(false, "dsh's finished step reports measured usage")
        }
        let piEnd = HarnessFormats.parsePiLine(
            "{\"type\":\"message_end\",\"message\":{\"role\":\"assistant\",\"content\":\"ok\","
                + "\"usage\":{\"input\":120,\"output\":9}}}"
        )
        let piUsage = piEnd.first { if case .usage = $0 { return true } else { return false } }
        let piText = piEnd.first { if case .finalText = $0 { return true } else { return false } }
        if case .usage(let tokens, _, let promptTokens)? = piUsage {
            check(tokens == 9 && promptTokens == 120, "pi's settled message reports measured usage")
        } else {
            check(false, "pi's settled message reports measured usage")
        }
        check(piText != nil, "pi's settled message still supplies the fallback text")

        // A 404 from oh-my-pi names the version gap instead of a bare status.
        if let omp = HarnessPreset.find("omp"), let dsh = HarnessPreset.find("deepseek-harness") {
            let hint = HarnessStore.explain("omp 404 404 page not found", preset: omp)
            check(hint?.contains("0.13.3") == true, "an oh-my-pi 404 names the Ollama version gap")
            check(hint?.contains("models.yml") == true, "the 404 hint names the chat-completions escape hatch")
            check(HarnessStore.explain("boom", preset: omp) == nil, "an oh-my-pi failure without a 404 is left alone")
            check(HarnessStore.explain("404 page not found", preset: dsh) == nil,
                  "another harness keeps its own 404 text")
            check(omp.modelHint.contains("chat-completions"), "the oh-my-pi model hint names the provider escape hatch")

            // dsh resolves its key through the variable its settings name, and a
            // local Ollama route there usually names OLLAMA_API_KEY.
            let env = HarnessStore.cliEnvironment(preset: dsh, apiKey: "k")
            check(env["DEEPSEEK_API_KEY"] == "k", "dsh receives the key it documents")
            check(env["OLLAMA_API_KEY"] == "k", "dsh also receives the local Ollama key variable")
            check(HarnessStore.cliEnvironment(preset: dsh, apiKey: " ").isEmpty, "a blank key exports nothing")
            check(HarnessStore.cliEnvironment(preset: omp, apiKey: "k").isEmpty,
                  "oh-my-pi reads its own config rather than a key variable")

            // A CLI error must not claim an address it does not have.
            let cliStore = HarnessStore()
            let piFriendly = cliStore.friendly("connection reset by peer", preset: HarnessPreset.find("pi")!)
            check(!piFriendly.contains("not reachable at ."), "a CLI failure never names an empty address")

            // dsh exits 1 on max-tokens after a valid answer, so the reply stands.
            check(HarnessStore.trailingText(finalFallback: "ok", sawText: false) == "ok",
                  "a final-only answer survives a failed run")
            check(HarnessStore.trailingText(finalFallback: "ok", sawText: true) == nil,
                  "streamed text is not duplicated by the final answer")
            check(HarnessStore.trailingText(finalFallback: "", sawText: false) == nil,
                  "an empty final answer emits nothing")

            let kept = cliStore.cliFinish(message: "dsh exited with status 1", sawText: true, preset: dsh)
            check(kept.completed, "text that already streamed survives a non-zero exit")
            check(kept.note?.contains("status 1") == true, "the exit detail is kept as the note")
            let dropped = cliStore.cliFinish(message: "dsh exited with status 1", sawText: false, preset: dsh)
            check(!dropped.completed, "a silent non-zero exit is still a failure")
        }

        // Forge: a measured build → capture → review → revise loop. The first pass is
        // deliberately off the approved sheet, so these checks fail if the review ever
        // becomes canned text that cannot see the render.
        let forgeRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ls-forge-harness-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: forgeRoot) }
        var forge = ForgeRunner(direction: ForgeCatalogue.defaultDirection, root: forgeRoot)
        check(forge.run.phase == .idle, "forge starts idle after the direction is written")
        check(forge.run.log.count >= 3, "forge records the direction, materials and queue up front")
        check(forge.run.assets.count == 4 && forge.run.direction.roundCount == 2, "forge queues four assets across two rounds")
        if let first = forge.run.assets.first {
            check(abs(first.form.baseWidth - first.target.baseWidth) > 0.1, "forge's first pass starts visibly off the sheet")
            check(first.form.facets < first.target.facets, "forge's first pass starts with fewer facets")
            let trim = first.materials.first { $0.role == .trim }?.color
            check(trim != forge.run.direction.trimMaterial.color, "forge's first pass starts with drifted trim")
        }

        forge.start()
        var forgeTicks = 0
        var sawNeedsWork = false
        var sawAccepted = false
        while !forge.isFinished && forgeTicks < 4_000 {
            let outcome = forge.tick()
            if outcome.completedStep {
                sawNeedsWork = sawNeedsWork || forge.run.assets.contains { $0.review?.verdict == .needsWork }
                sawAccepted = sawAccepted || forge.run.assets.contains { $0.review?.verdict == .accepted }
            }
            forgeTicks += 1
        }
        check(forge.run.phase == .complete, "forge completes without a stuck step")
        check(sawNeedsWork, "forge's review asked for a revision")
        check(sawAccepted, "forge's review accepted a capture")
        check(forge.run.assets.allSatisfy { $0.status == .accepted }, "every forge asset locked")
        check(forge.run.assets.allSatisfy { $0.attempt <= $0.maxAttempts }, "no forge asset exceeded its attempt ceiling")
        check(forge.run.assets.allSatisfy { asset in
            asset.steps.allSatisfy { $0.status != .done || $0.finishedAt != nil }
        }, "every finished forge step carries a timestamp")

        if let core = forge.run.assets.first,
           let firstReview = core.reviews.first,
           let lastReview = core.reviews.last {
            check(core.reviews.count == 2, "the hero asset converged in one revision")
            check(firstReview.score < 0.9 && lastReview.score >= 0.9, "the measured score moved past the acceptance gate")
            check(firstReview.findings.contains { $0.severity == .major }, "the first review names a major gap")
            check(!lastReview.findings.contains { $0.severity != .minor }, "the accepted review has no major gaps left")
            check(lastReview.metrics.coverageMatch > firstReview.metrics.coverageMatch, "silhouette match improved after the notes")
            check(lastReview.metrics.materialMatch > firstReview.metrics.materialMatch, "trim match improved after the notes")
            check(lastReview.metrics.score == lastReview.score, "the review score is the metric score")
            if let reference = core.steps.last(where: { $0.kind == .concept })?.artifacts.first?.path {
                check(FileManager.default.fileExists(atPath: reference), "the approved frame is on disk")
                check((ForgeImageAnalysis.analyzeFile(URL(fileURLWithPath: reference))?.coverage ?? 0) > 0.05,
                      "the approved frame has a measurable subject")
            } else {
                check(false, "the approved frame is on disk")
            }
            if let hero = lastReview.capturePath {
                check(FileManager.default.fileExists(atPath: hero), "the reviewed capture is on disk")
            } else {
                check(false, "the reviewed capture is on disk")
            }
        } else {
            check(false, "the hero asset has a review history")
        }
        check(forge.run.summaryPath != nil, "forge writes a contact sheet when the run ends")
        check(ForgeRunner.load(root: forgeRoot)?.assets.count == 4, "a forge run reloads from disk")

        let pauseRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("ls-forge-pause-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: pauseRoot) }
        var paused = ForgeRunner(direction: ForgeCatalogue.direction(id: "ember"), root: pauseRoot)
        paused.start()
        for _ in 0..<12 { _ = paused.tick() }
        paused.pause()
        let frozenRevision = paused.run.revision
        _ = paused.tick()
        check(paused.run.revision == frozenRevision, "a paused forge run does not advance")
        paused.resume()
        _ = paused.tick()
        check(paused.run.revision == frozenRevision + 1, "resuming advances the forge run")


        // Model Shop: shelves, safety rules, file grouping and persistence.
        check(ShopCatalog.product(id: "rune-2")?.repo == "quantilimited/rune-2", "Rune 2 is in the shop")
        check(ShopCatalog.product(id: "rune-1")?.repo == "quantilimited/rune-1", "Rune 1 is in the shop")
        check(ShopCatalog.heroProducts.map(\.id) == ["rune-2", "rune-1"], "Rune 2 and Rune 1 are the featured hero cards")
        check(ShopCatalog.products.count >= 50, "shop shelves combine Quanti AI and curated open models")
        check(ShopCatalog.products.allSatisfy { $0.url.scheme == "https" && ShopPaths.isValidRepo($0.repo) }, "every shop product points at a valid https repo")
        check(Set(ShopCatalog.products.map(\.id)).count == ShopCatalog.products.count, "shop product ids are unique")
        check(ShopCatalog.products(on: .quanti).contains { $0.id == "paragraph-novel" }, "Paragraph models sit on the Quanti shelf")
        check(!ShopCatalog.products(on: .quanti).contains { $0.hero }, "hero products are not repeated in the shelf grid")
        check(ShopCatalog.products.filter { $0.gated }.allSatisfy { $0.repo.contains("Xenon-1") }, "only Xenon tiers are gated")
        check(ShopCatalog.shelf(kind: "Code", params: "30B") == .coding, "code models go on the coding shelf")
        check(ShopCatalog.shelf(kind: "Text", params: "4B") == .light, "small models go on the small shelf")
        check(ShopCatalog.leadingBillions("14.8B") == 14.8, "parameter labels parse")

        let tempRoot = FileManager.default.temporaryDirectory.appendingPathComponent("ls-shop-paths-\(UUID().uuidString)", isDirectory: true)
        check(ShopPaths.folderName(for: "quantilimited/rune-2") == "quantilimited__rune-2", "repo folders use org__repo")
        check(!ShopPaths.folderName(for: "../../etc/passwd").contains("/"), "folder names are sanitised")
        check(!ShopPaths.isValidRepo("../../etc/passwd"), "invalid repo names are refused")
        check(!ShopPaths.isValidRepo("single"), "a repo needs an org and a name")
        check(ShopPaths.isValidRepo("quantilimited/rune-2"), "two-part repo names are valid")
        check(!ShopPaths.isSafeRelativePath("../model.gguf"), "parent path segments are refused")
        check(!ShopPaths.isSafeRelativePath("/etc/passwd"), "absolute paths are refused")
        check(ShopPaths.fileURL(root: tempRoot, repo: "acme/demo", file: "../escape.gguf") == nil, "file destinations cannot escape the repo folder")
        check(ShopPaths.fileURL(root: tempRoot, repo: "acme/demo", file: "sub/model.gguf")?.path.hasSuffix("acme__demo/sub/model.gguf") == true, "nested GGUF files keep their path")
        check(HuggingFaceCodec.resolveURL(repo: "acme/demo", path: "../secret") == nil, "resolve URLs refuse traversal")
        check(HuggingFaceCodec.resolveURL(repo: "quantilimited/rune-2", path: "config.json")?.absoluteString.contains("/quantilimited/rune-2/resolve/main/config.json") == true, "resolve URL points at the HF main revision")
        check(ShopPaths.fits(required: 100, available: 100 + 64 * 1_024 * 1_024), "disk fit check accepts exactly enough space")
        check(!ShopPaths.fits(required: 200 * 1_024 * 1_024, available: 100 * 1_024 * 1_024), "disk fit check refuses too little space")

        let searchFixture = """
        [{"id":"quantilimited/rune-2","downloads":90,"likes":1,"pipeline_tag":"text-generation","gated":false,"tags":["license:apache-2.0","text-generation"]},
         {"id":"quantilimited/Xenon-1-Lite","downloads":0,"likes":1,"pipeline_tag":"text-to-3d","gated":"manual","tags":["license:other"]},
         {"id":"broken"}]
        """
        let parsedSearch = HuggingFaceCodec.parseSearch(Data(searchFixture.utf8))
        check(parsedSearch.count == 2, "search parsing skips malformed rows")
        check(parsedSearch.first?.id == "quantilimited/rune-2", "search keeps the repo id")
        check(parsedSearch.first?.license == "apache-2.0", "search reads the licence tag")
        check(parsedSearch.last?.gated == true, "string gated values count as gated")
        check(parsedSearch.first?.product.org == "quantilimited", "search result builds a product with its org")

        let modelFixture = """
        {"id":"acme/demo","gated":false,"pipeline_tag":"text-generation","downloads":12,"likes":3,
         "cardData":{"license":"mit"},"tags":["license:mit"],
         "siblings":[{"rfilename":"README.md"},{"rfilename":"config.json","size":900},
          {"rfilename":"tokenizer.json","size":100},{"rfilename":"chat_template.jinja","size":10},
          {"rfilename":"model-00001-of-00002.safetensors","size":5000},
          {"rfilename":"model-00002-of-00002.safetensors","size":4000},
          {"rfilename":"model.safetensors.index.json","size":200}]}
        """
        let detail = HuggingFaceCodec.parseModel(Data(modelFixture.utf8), repo: "acme/demo")
        check(detail?.files.count == 7, "model detail lists every sibling file")
        check(detail?.license == "mit", "model detail prefers cardData licence")
        let snapshot = HuggingFaceCodec.snapshotFiles(detail?.files ?? [])
        check(snapshot.count == 6 && !snapshot.contains { $0.name == "README.md" }, "MLX snapshot keeps weights, config and tokenizer only")
        check(HuggingFaceCodec.mlxVariant(detail?.files ?? [])?.bytes == 10_210, "MLX snapshot sums real byte sizes")
        let adapterFixture = """
        {"siblings":[{"rfilename":"config.json","size":1},{"rfilename":"adapter_config.json","size":1},{"rfilename":"adapter_model.safetensors","size":5}]}
        """
        let adapterDetail = HuggingFaceCodec.parseModel(Data(adapterFixture.utf8), repo: "acme/lora")
        check(HuggingFaceCodec.mlxVariant(adapterDetail?.files ?? []) == nil, "LoRA adapters are not offered as MLX snapshots")

        let ggufFiles: [ShopFile] = [
            ShopFile(path: "model-Q4_K_M.gguf", bytes: 400),
            ShopFile(path: "model-Q8_0.gguf", bytes: 800),
            ShopFile(path: "model-Q2_K.gguf", bytes: 200),
            ShopFile(path: "mmproj-F16.gguf", bytes: 50),
            ShopFile(path: "big-Q4_K_M-00001-of-00002.gguf", bytes: 1_000),
            ShopFile(path: "big-Q4_K_M-00002-of-00002.gguf", bytes: 900),
            ShopFile(path: "README.md", bytes: 1)
        ]
        let quants = HuggingFaceCodec.ggufVariants(ggufFiles)
        check(HuggingFaceCodec.isAccessoryGGUF("MTP/dflash-Qwen4-35B-A3B-Q4_K_M.gguf"), "MTP draft heads are not runnable GGUFs")
        check(!HuggingFaceCodec.isAccessoryGGUF("UD-Q4_K_M/model-00001-of-00002.gguf"), "complete quant shards remain runnable")
        check(HuggingFaceCodec.ggufVariants([ShopFile(path: "MTP/dflash-Q4_K_M.gguf", bytes: 240_357_440)]).isEmpty, "model shop never offers MTP draft files as model weights")
        check(quants.allSatisfy { $0.engine == .llama }, "GGUF variants route to llama.cpp")
        check(quants.allSatisfy { !$0.files.contains { $0.path.contains("mmproj") } }, "vision projectors are skipped")
        check(quants.first?.label == "Q4_K_M" && quants.first?.recommended == true, "Q4_K_M is recommended first")
        check(quants.contains { $0.files.count == 2 && $0.bytes == 1_900 }, "split GGUF shards group into one variant")
        check(quants.filter { $0.label.contains("Q4_K_M") }.count == 2, "duplicate quant labels stay distinct")
        check(Set(quants.map(\.label)).count == quants.count, "every GGUF variant gets a unique label")
        check(quants.contains { $0.label == "big-Q4_K_M" && $0.files.count == 2 }, "a duplicate quant falls back to its file base name")
        check(HuggingFaceCodec.quantLabel("Qwen3.5-9B.Q4_K_M.gguf") == "Q4_K_M", "quant labels parse from filenames")
        check(HuggingFaceCodec.quantLabel("model-IQ4_XS.gguf") == "IQ4_XS", "IQ quants parse from filenames")

        let demoProduct = HFSearchResult(id: "acme/demo", downloads: 1, likes: 1, pipelineTag: nil, license: nil, gated: false, tags: []).product
        let allVariants = HuggingFaceCodec.variants(product: demoProduct, files: detail?.files ?? [])
        check(HuggingFaceCodec.defaultVariant(allVariants, ollamaReachable: true)?.engine == .mlx, "full checkpoints default to the MLX snapshot when there is no GGUF")
        let ggufProduct = HFSearchResult(id: "acme/gguf", downloads: 1, likes: 1, pipelineTag: nil, license: nil, gated: false, tags: []).product
        let mixed = HuggingFaceCodec.variants(product: ggufProduct, files: ggufFiles + (detail?.files ?? []))
        check(HuggingFaceCodec.defaultVariant(mixed, ollamaReachable: true)?.engine == .llama, "GGUF is the default when present")
        let mlxAndOllama = HuggingFaceCodec.variants(product: ShopCatalog.product(id: "catalog-qwen3-4b")!, files: detail?.files ?? [])
        check(HuggingFaceCodec.defaultVariant(mlxAndOllama, ollamaReachable: true)?.engine == .ollama, "Ollama tag wins when its server answers")
        check(HuggingFaceCodec.defaultVariant(mlxAndOllama, ollamaReachable: false)?.engine == .mlx, "MLX snapshot is the fallback without Ollama")
        check(HuggingFaceCodec.defaultVariant(HuggingFaceCodec.variants(product: ShopCatalog.rune2, files: detail?.files ?? []), ollamaReachable: true)?.engine == .mlx, "Rune 2 defaults to its MLX snapshot")
        check(HuggingFaceCodec.ollamaVariant(tag: "qwen3:4b").isOllama, "Ollama variants carry a tag")

        check(OllamaProgress.parse("pulling manifest")?.label == "Reading manifest…", "manifest line is recognised")
        let pulling = OllamaProgress.parse("pulling 96c415656d37:  23% ▕███       ▏ 1.1 GB/4.7 GB  9.8 MB/s")
        check(pulling?.fraction != nil && abs((pulling?.fraction ?? 0) - 0.23) < 0.001, "ollama percent becomes a fraction")
        check(pulling?.label.contains("96c415656d37") == true, "ollama status keeps the layer")
        check(OllamaProgress.parse("success")?.fraction == 1, "success completes the pull")
        check(OllamaProgress.parse("   ") == nil, "blank lines are ignored")

        if let mlxPreset = HarnessPreset.find("mlx") {
            check(HarnessFormats.chatEndpoint(preset: mlxPreset, base: "http://127.0.0.1:8081")?.absoluteString == "http://127.0.0.1:8081/v1/chat/completions", "MLX uses OpenAI chat completions")
            check(mlxPreset.executable == "mlx_lm.server", "MLX detects mlx_lm.server")
        } else {
            check(false, "MLX harness preset exists")
        }

        // Shop store: installed library reloads, merges existing Ollama tags, and
        // refuses to delete anything outside its own model folder.
        let shopRoot = FileManager.default.temporaryDirectory.appendingPathComponent("ls-shop-store-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: shopRoot) }
        let demoFolder = ShopPaths.folder(for: "acme/demo", root: shopRoot)
        let demoFile = demoFolder.appendingPathComponent("model-Q4_K_M.gguf")
        try? FileManager.default.createDirectory(at: demoFolder, withIntermediateDirectories: true)
        try? Data(repeating: 7, count: 64).write(to: demoFile)
        let seeded = InstalledModel(id: "acme/demo::llama.cpp::Q4_K_M", name: "Demo", repo: "acme/demo", engine: .llama, variantLabel: "Q4_K_M", path: demoFile.path, bytes: 64, ollamaTag: nil, installedAt: Date(), owned: true)
        let ghost = InstalledModel(id: "acme/ghost::mlx::MLX snapshot", name: "Ghost", repo: "acme/ghost", engine: .mlx, variantLabel: "MLX snapshot", path: demoFolder.appendingPathComponent("missing.safetensors").path, bytes: 10, ollamaTag: nil, installedAt: Date(), owned: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? encoder.encode([seeded, ghost]).write(to: shopRoot.appendingPathComponent("installed.json"))
        let shop = ShopStore(root: shopRoot)
        check(shop.installed.map(\.id) == [seeded.id], "installed library reloads and drops missing files")
        let existing = OllamaModel(name: "qwen3:0.6b", model: "qwen3:0.6b", size: 522_000_000, modifiedAt: nil, details: nil)
        let merged = shop.library(ollamaModels: [existing])
        check(merged.contains { $0.id == seeded.id } && merged.contains { $0.id == "ollama-existing::qwen3:0.6b" }, "library merges installed models with existing Ollama tags")
        check(merged.first { $0.id == "ollama-existing::qwen3:0.6b" }?.owned == false, "pre-existing Ollama tags are not owned by the shop")
        check(shop.installedModel(for: ShopCatalog.rune2) == nil, "Rune 2 starts uninstalled")
        let outside = FileManager.default.temporaryDirectory.appendingPathComponent("ls-shop-outside-\(UUID().uuidString).txt")
        try? "keep".write(to: outside, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: outside) }
        let outsideModel = InstalledModel(id: "evil/outside::llama.cpp::x", name: "Outside", repo: "evil/outside", engine: .llama, variantLabel: "x", path: outside.path, bytes: 4, ollamaTag: nil, installedAt: Date(), owned: true)
        shop.remove(outsideModel, harness: HarnessStore())
        check(FileManager.default.fileExists(atPath: outside.path), "remove refuses files outside the model folder")
        check(shop.notice?.isError == true, "refused removal shows an error notice")
        shop.remove(seeded, harness: HarnessStore())
        check(!FileManager.default.fileExists(atPath: demoFile.path), "removing an installed model deletes its file")
        check(shop.installed.isEmpty, "removing an installed model updates the library")
        check(ShopStore(root: shopRoot).installed.isEmpty, "removal is persisted to installed.json")
        let loadedAgain = ShopStore(root: shopRoot)
        check(loadedAgain.downloads.isEmpty && loadedAgain.activeDownloadID == nil, "shop store starts with no transfers")

        print(failures == 0 ? "HARNESS PASS" : "HARNESS FAILURES: \(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
