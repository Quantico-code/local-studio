import Foundation

/// Optional integration check: send one real prompt through each installed CLI
/// harness using the same HarnessStore path the app uses. Not part of test.sh
/// because it needs the harnesses installed, configured and able to reach a model.
@main
struct LiveCLIHarness {
    static func main() {
        setbuf(stdout, nil)
        let targets = Array(CommandLine.arguments.dropFirst()).filter { !$0.hasPrefix("-") }
        let ids = targets.isEmpty ? ["pi", "deepseek-harness", "omp"] : targets
        let sandbox = NSTemporaryDirectory() + "hearth-cli-sandbox"
        try? FileManager.default.createDirectory(atPath: sandbox, withIntermediateDirectories: true)

        let store = HarnessStore.shared
        store.start()
        _ = wait(seconds: 6, until: { store.ollamaModels.isEmpty == false })

        var failures = 0
        var skipped = 0
        for id in ids {
            guard let preset = HarnessPreset.find(id) else {
                print("FAIL  unknown harness \(id)")
                failures += 1
                continue
            }
            store.select(id)
            guard store.status(for: preset).isReady else {
                print("SKIP  \(preset.name): \(store.status(for: preset).label)")
                skipped += 1
                continue
            }
            var config = store.config(for: preset)
            config.workingDirectory = sandbox
            if let model = model(for: preset, saved: config.model, store: store) {
                config.model = model
            }
            store.update(config, for: preset, detectAfter: false)

            var text = ""
            var firstToken: TimeInterval?
            var finished = false
            var failure: String?
            let started = Date()
            store.send(
                messages: [ChatTurn(role: "user", content: "Reply with exactly: harness online")],
                onPhase: { phase in
                    if phase == .firstToken, firstToken == nil {
                        firstToken = Date().timeIntervalSince(started)
                    }
                },
                onDelta: { text += $0 },
                onUsage: { _, _, _ in },
                onDone: { finished = true },
                onError: { message in
                    failure = message
                    finished = true
                }
            )
            // A small model on a CPU-only Mac can spend minutes prefilling a
            // harness's preamble before the first token arrives.
            if !wait(seconds: 600, until: { finished }) {
                store.cancel()
                print("FAIL  \(preset.name): no result within 600s")
                failures += 1
                continue
            }
            let elapsed = Date().timeIntervalSince(started)
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            if let failure {
                print("FAIL  \(preset.name): \(failure)")
                failures += 1
                continue
            }
            guard !trimmed.isEmpty else {
                print("FAIL  \(preset.name): returned no text")
                failures += 1
                continue
            }
            let firstLine = trimmed.split(separator: "\n").first.map(String.init) ?? trimmed
            let firstText = firstToken.map { String(format: "first token %.1fs · ", $0) } ?? ""
            print("PASS  \(preset.name) · \(firstText)\(String(format: "%.1fs wall", elapsed)) · "
                  + "\(trimmed.count) chars · \(firstLine.prefix(90))")
        }

        if skipped > 0 { print("SKIPPED: \(skipped) harness(es) not installed") }
        print(failures == 0 ? "LIVE CLI PASS" : "LIVE CLI FAILURES: \(failures)")
        exit(failures == 0 ? 0 : 1)
    }

    /// `HEARTH_LIVE_MODEL` overrides whatever the app has saved, so a check can
    /// use a small model on a slow machine without editing the app's selection.
    /// A saved model stands when there is no override.
    private static func model(for preset: HarnessPreset, saved: String, store: HarnessStore) -> String? {
        let environment = ProcessInfo.processInfo.environment
        // One harness may need a provider-qualified selector while another needs
        // a bare tag, so each gets its own override, with one shared fallback.
        let key = "HEARTH_LIVE_MODEL_" + preset.id.uppercased().replacingOccurrences(of: "-", with: "_")
        let override = [environment[key], environment["HEARTH_LIVE_MODEL"]]
            .compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
        if let override { return selector(for: preset, model: override) }
        if !saved.isEmpty { return nil }
        guard let local = store.ollamaModels.first?.name else { return nil }
        return selector(for: preset, model: local)
    }

    /// omp needs a provider prefix. A full selector passes through, so a
    /// chat-completions provider can stand in for `ollama/` on an Ollama older
    /// than 0.13.3 (which only serves the Responses API from that version).
    private static func selector(for preset: HarnessPreset, model: String) -> String? {
        switch preset.id {
        case "omp": return model.contains("/") ? model : "ollama/\(model)"
        case "pi": return model
        default: return nil
        }
    }

    private static func wait(seconds: TimeInterval, until condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        return condition()
    }
}
