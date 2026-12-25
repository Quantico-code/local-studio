import Foundation

/// The Use button: turns an installed model into a live chat route using MLX,
/// Ollama or llama.cpp, and says plainly which piece is missing if it cannot.
extension ShopStore {
    func use(_ model: InstalledModel, harness: HarnessStore, store: PreviewStore) {
        if let issue = model.availabilityIssue {
            notice = .error("\(model.name) cannot run", issue)
            return
        }
        switch model.engine {
        case .ollama:
            guard let tag = model.ollamaTag else { return }
            harness.selectModel(tag, harnessID: "ollama")
            harness.refreshOllama()
            store.modelName = tag
            store.page = .chat
            store.log("shop · using \(tag) on Ollama")
        case .llama:
            useLlama(model, harness: harness, store: store)
        case .mlx:
            useMLX(model, harness: harness, store: store)
        }
    }

    private func useLlama(_ model: InstalledModel, harness: HarnessStore, store: PreviewStore) {
        guard !model.path.isEmpty, fileManager.fileExists(atPath: model.path) else {
            notice = .error("\(model.name) is missing", "The model file is no longer at \(model.path). Download it again from the shop.")
            return
        }
        if let executable = ShopServers.findExecutable("llama-server") {
            let port = 8089
            let log = serverFolder.appendingPathComponent("llama-server-\(port).log")
            let args = ["-m", model.path, "--host", "127.0.0.1", "--port", String(port), "-c", "4096"]
            guard servers.launch(key: "llama", executable: executable, arguments: args, logURL: log) else {
                notice = .error("Could not start llama-server", "Check that \(model.path) is readable, then press Use again.")
                return
            }
            notice = .info("Starting llama.cpp", "Loading \(model.name) with llama-server. Chat opens when the server answers.")
            waitForServer(base: "http://127.0.0.1:\(port)", attempts: 90) { [weak self] ready in
                guard let self else { return }
                guard ready, let preset = HarnessPreset.find("llamacpp") else {
                    let tail = self.servers.logTail(logURL: log)
                    self.notice = .error(
                        "llama-server did not answer",
                        tail.isEmpty
                            ? "The model may not fit in memory. The log is at \(log.path)."
                            : String(tail.suffix(300))
                    )
                    return
                }
                var config = harness.config(for: preset)
                config.baseURL = "http://127.0.0.1:\(port)"
                config.model = model.name
                harness.select("llamacpp")
                harness.update(config, for: preset)
                self.finishUse(model, engine: "llama.cpp", detail: "llama-server is serving port \(port).", harness: harness, store: store)
            }
            return
        }
        if let executable = ShopServers.findExecutable("ollama"), ollamaReachable(harness) {
            addToOllama(model, executable: executable, harness: harness, store: store)
            return
        }
        notice = .error(
            "llama.cpp is not installed",
            "Install it with `brew install llama.cpp`, or install Ollama to run GGUF files. \(model.name) is saved at \(model.path)."
        )
    }

    /// Without llama-server, a downloaded GGUF can still run through Ollama:
    /// `ollama create` registers it under quanti/<slug>.
    private func addToOllama(_ model: InstalledModel, executable: String, harness: HarnessStore, store: PreviewStore) {
        let tag = "quanti/\(model.slug)"
        let modelfile = serverFolder.appendingPathComponent("Modelfile-\(model.slug)")
        do {
            try fileManager.createDirectory(at: modelfile.deletingLastPathComponent(), withIntermediateDirectories: true)
            try "FROM \(model.path)\n".write(to: modelfile, atomically: true, encoding: .utf8)
        } catch {
            notice = .error("Could not prepare \(model.name) for Ollama", error.localizedDescription)
            return
        }
        notice = .info("Adding \(model.name) to Ollama", "llama-server is not installed, so Quanti AI registers the GGUF with Ollama as \(tag).")
        ShopServers.run(executable: executable, arguments: ["create", tag, "-f", modelfile.path]) { [weak self] status, output in
            guard let self else { return }
            guard status == 0 else {
                let detail = output.trimmingCharacters(in: .whitespacesAndNewlines)
                self.notice = .error(
                    "Ollama could not add \(model.name)",
                    detail.isEmpty ? "ollama create exited with status \(status)." : String(detail.suffix(300))
                )
                return
            }
            harness.refreshOllama()
            harness.selectModel(tag, harnessID: "ollama")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { harness.refreshOllama() }
            self.finishUse(model, engine: "Ollama", detail: "Saved as \(tag).", harness: harness, store: store)
        }
    }

    private func useMLX(_ model: InstalledModel, harness: HarnessStore, store: PreviewStore) {
        guard ShopServers.isAppleSilicon else {
            notice = .error(
                "MLX needs Apple Silicon",
                "\(model.name) is saved, but MLX runs only on Apple Silicon Macs. This Mac is Intel: use a GGUF option with llama.cpp or Ollama instead."
            )
            return
        }
        guard !model.path.isEmpty, fileManager.fileExists(atPath: model.path) else {
            notice = .error("\(model.name) is missing", "The model folder is no longer at \(model.path). Download it again from the shop.")
            return
        }
        guard let preset = HarnessPreset.find("mlx"), let executable = ShopServers.findExecutable("mlx_lm.server") else {
            notice = .error(
                "MLX LM is not installed",
                "Install it with `pip3 install mlx-lm`, then press Use again. \(model.name) is saved at \(model.path)."
            )
            return
        }
        let port = 8081
        let log = serverFolder.appendingPathComponent("mlx-server-\(port).log")
        let args = ["--model", model.path, "--host", "127.0.0.1", "--port", String(port)]
        guard servers.launch(key: "mlx", executable: executable, arguments: args, logURL: log) else {
            notice = .error("Could not start mlx_lm.server", "Check that \(executable) runs, then press Use again.")
            return
        }
        notice = .info("Starting MLX", "Loading \(model.name) with mlx_lm.server. Chat opens when the server answers.")
        waitForServer(base: "http://127.0.0.1:\(port)", attempts: 120) { [weak self] ready in
            guard let self else { return }
            guard ready else {
                let tail = self.servers.logTail(logURL: log)
                self.notice = .error(
                    "mlx_lm.server did not answer",
                    tail.isEmpty
                        ? "The model may need more memory. The log is at \(log.path)."
                        : String(tail.suffix(300))
                )
                return
            }
            var config = harness.config(for: preset)
            config.baseURL = "http://127.0.0.1:\(port)"
            config.model = model.name
            harness.select("mlx")
            harness.update(config, for: preset)
            self.finishUse(model, engine: "MLX", detail: "mlx_lm.server is serving port \(port).", harness: harness, store: store)
        }
    }

    private func finishUse(_ model: InstalledModel, engine: String, detail: String, harness: HarnessStore, store: PreviewStore) {
        store.modelName = model.name
        store.page = .chat
        store.log("shop · using \(model.name) on \(engine)")
        notice = .info("\(model.name) is live on \(engine)", detail)
    }

    private func waitForServer(base: String, attempts: Int, completion: @escaping (Bool) -> Void) {
        guard let url = URL(string: base + "/v1/models") else {
            completion(false)
            return
        }
        probe(url: url, remaining: max(1, attempts), completion: completion)
    }

    private func probe(url: URL, remaining: Int, completion: @escaping (Bool) -> Void) {
        guard remaining > 0 else {
            completion(false)
            return
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 1.5
        URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if error == nil, (200..<300).contains(status) {
                DispatchQueue.main.async { completion(true) }
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self?.probe(url: url, remaining: remaining - 1, completion: completion)
            }
        }.resume()
    }
}
