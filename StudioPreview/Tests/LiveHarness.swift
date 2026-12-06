import Foundation

/// Optional integration check for a machine with Ollama running. It loads an
/// installed model, sends one real prompt through HarnessStore, verifies the
/// streamed text and token metrics, then unloads the model. Not part of test.sh
/// because it needs a local server and real weights.
@main
struct LiveHarness {
    static func main() {
        setbuf(stdout, nil)
        guard let ollama = HarnessPreset.find("ollama") else {
            fail("Ollama preset is missing")
        }
        let store = HarnessStore.shared
        store.start()

        guard wait(seconds: 8, until: { store.status(for: ollama).isReady }) else {
            fail("Ollama is not reachable: \(store.status(for: ollama).label)")
        }
        guard let model = store.ollamaModels.first(where: { $0.name == "qwen3:4b" })?.name
                ?? store.ollamaModels.first?.name else {
            fail("No Ollama models are installed")
        }
        print("ollama: \(store.ollamaModels.count) installed, using \(model)")

        store.select("ollama")
        store.selectModel(model, harnessID: "ollama")
        guard store.status(for: ollama).isReady else {
            fail("Ollama status is not ready after selection")
        }

        store.loadOllamaModel(model)
        let loaded = wait(seconds: 240, until: { store.isLoaded(model) })
        if loaded {
            print("load: \(model) resident at \(store.loadedSize(model) ?? "unknown size")")
        } else {
            print("load: model did not report resident within 240s; chat will load it instead")
        }

        var text = ""
        var tokens = 0
        var promptTokens = 0
        var finished = false
        var errorMessage: String?
        let started = Date()
        store.send(
            messages: [ChatTurn(role: "user", content: "Reply with exactly: harness online")],
            onPhase: { phase in
                if phase == .firstToken { print("chat: first token") }
            },
            onDelta: { delta in
                text += delta
            },
            onUsage: { completion, _, prompt in
                tokens = completion
                promptTokens = prompt ?? 0
            },
            onDone: {
                finished = true
            },
            onError: { message in
                errorMessage = message
                finished = true
            }
        )

        guard wait(seconds: 300, until: { finished }) else {
            store.cancel()
            fail("Ollama chat did not finish within 300s")
        }
        if let errorMessage {
            fail("Ollama chat failed: \(errorMessage)")
        }
        let elapsed = Date().timeIntervalSince(started)
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            fail("Ollama returned no text")
        }
        if tokens == 0 {
            fail("Ollama returned no eval_count")
        }
        let speed = Double(tokens) / max(0.1, elapsed)
        print("chat: \(text.trimmingCharacters(in: .whitespacesAndNewlines))")
        print(String(format: "chat: %d completion tokens · %d prompt tokens · %.1fs wall · %.2f tok/s",
                     tokens, promptTokens, elapsed, speed))

        if loaded {
            store.unloadOllamaModel(model)
            let unloaded = wait(seconds: 60, until: { !store.isLoaded(model) })
            print(unloaded ? "unload: model released" : "unload: still resident after 60s")
        }

        guard store.lastError == nil else {
            fail("Harness error: \(store.lastError ?? "")")
        }
        print("LIVE HARNESS PASS")
        exit(0)
    }

    private static func wait(seconds: TimeInterval, until condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if condition() { return true }
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        return condition()
    }

    private static func fail(_ message: String) -> Never {
        print("LIVE HARNESS FAIL: \(message)")
        exit(1)
    }
}
