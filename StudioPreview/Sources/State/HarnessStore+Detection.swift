import Combine
import Foundation

extension HarnessStore {

    // MARK: - Lifecycle and detection

    func start() {
        guard !started else { return }
        started = true
        refreshOllama()
        for preset in HarnessPreset.all where preset.isCLI {
            detectCLI(preset)
        }
        if let preset = activePreset, preset.id != "ollama" {
            detect(preset)
        }
    }

    func detect(_ preset: HarnessPreset) {
        switch preset.transport {
        case .cli:
            detectCLI(preset)
        case .http:
            if preset.id == "ollama" {
                refreshOllama()
            } else {
                detectHTTP(preset)
            }
        }
    }

    func detectCLI(_ preset: HarnessPreset) {
        if let path = resolvedExecutable(for: preset) {
            statuses[preset.id] = .ready("Found · \(path)")
        } else {
            statuses[preset.id] = .missing("Not installed · \(preset.executable ?? preset.id)")
        }
    }

    func detectHTTP(_ preset: HarnessPreset) {
        let config = config(for: preset)
        guard !HarnessFormats.normalizedBase(config.baseURL).isEmpty else {
            statuses[preset.id] = .missing("Add a base URL")
            return
        }
        if preset.requiresKey && !hasKey(for: preset) {
            statuses[preset.id] = .missing("Add an API key")
            return
        }
        statuses[preset.id] = .checking
        let endpoints = HarnessFormats.modelEndpoints(preset: preset, base: config.baseURL)
        probe(endpoints: endpoints, preset: preset)
    }

    func probe(endpoints: [URL], preset: HarnessPreset) {
        guard let endpoint = endpoints.first else {
            statuses[preset.id] = .failed("No endpoint")
            return
        }
        var request = URLRequest(url: endpoint)
        request.timeoutInterval = 4
        for (name, value) in HarnessFormats.bearerHeaders(apiKey: apiKey(for: preset)) {
            request.setValue(value, forHTTPHeaderField: name)
        }
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if let error {
                DispatchQueue.main.async {
                    if status == 401 {
                        self.statuses[preset.id] = .missing("API key rejected")
                    } else {
                        self.statuses[preset.id] = .failed(self.connectionFailure(error, preset))
                    }
                }
                return
            }
            if status == 401 || status == 403 {
                DispatchQueue.main.async { self.statuses[preset.id] = .missing("API key rejected") }
                return
            }
            if (200..<300).contains(status), let data {
                let models = HarnessFormats.parseOpenAIModels(data)
                DispatchQueue.main.async {
                    if models.isEmpty {
                        self.statuses[preset.id] = .ready("Server reachable")
                    } else {
                        self.statuses[preset.id] = .ready("\(models.count) models · \(endpoint.host ?? "local")")
                    }
                }
                return
            }
            if endpoints.count > 1 {
                DispatchQueue.main.async { self.probe(endpoints: Array(endpoints.dropFirst()), preset: preset) }
                return
            }
            if status == 404 && endpoints.count == 1 {
                DispatchQueue.main.async { self.statuses[preset.id] = .failed("Endpoint answered 404 · check the base URL") }
                return
            }
            DispatchQueue.main.async {
                self.statuses[preset.id] = .failed("No server at \(endpoint.host ?? "endpoint"):\(endpoint.port ?? 80)")
            }
        }.resume()
    }

    func connectionFailure(_ error: Error, _ preset: HarnessPreset) -> String {
        let base = config(for: preset).baseURL
        if preset.id == "strata" { return "Not running · start with strata launch" }
        return "Cannot reach \(base)"
    }

    // MARK: - Ollama models and loading

    func refreshOllama() {
        guard let preset = HarnessPreset.find("ollama") else { return }
        let config = config(for: preset)
        guard let tagsURL = HarnessFormats.modelsURL(preset: preset, base: config.baseURL) else { return }
        var request = URLRequest(url: tagsURL)
        request.timeoutInterval = 4
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard error == nil, (200..<300).contains(status), let data else {
                DispatchQueue.main.async {
                    self.ollamaModels = []
                    self.loadedModels = []
                    self.statuses["ollama"] = .failed("Ollama not reachable at \(config.baseURL)")
                }
                return
            }
            let models = HarnessFormats.parseOllamaTags(data)
            DispatchQueue.main.async {
                self.ollamaModels = models.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
                self.statuses["ollama"] = .ready("\(models.count) installed · \(self.loadedModels.count) loaded")
                self.refreshLoaded()
            }
        }.resume()
    }

    func refreshLoaded() {
        guard let preset = HarnessPreset.find("ollama"),
              let url = HarnessFormats.ollamaPSURL(base: config(for: preset).baseURL)
        else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 4
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self, error == nil,
                  (response as? HTTPURLResponse).map({ (200..<300).contains($0.statusCode) }) == true,
                  let data
            else { return }
            let loaded = HarnessFormats.parseOllamaPS(data)
            DispatchQueue.main.async {
                self.loadedModels = loaded
                self.updateResidentContext(
                    loaded.first { $0.name == self.activeModel }?.contextLength
                )
                let installed = self.ollamaModels.count
                self.statuses["ollama"] = .ready("\(installed) installed · \(loaded.count) loaded")
            }
        }.resume()
    }

    func isLoaded(_ model: String) -> Bool {
        loadedModels.contains { $0.name == model }
    }

    func loadedSize(_ model: String) -> String? {
        guard let entry = loadedModels.first(where: { $0.name == model }) else { return nil }
        return MachineInfo.bytes(UInt64(max(0, entry.sizeVRAM > 0 ? entry.sizeVRAM : entry.size)))
    }

    func loadOllamaModel(_ name: String) {
        sendKeepAlive(name, keepAlive: -1)
    }

    func unloadOllamaModel(_ name: String) {
        sendKeepAlive(name, keepAlive: 0)
    }

    func sendKeepAlive(_ name: String, keepAlive: Int) {
        guard let preset = HarnessPreset.find("ollama"),
              let url = HarnessFormats.ollamaGenerateURL(base: config(for: preset).baseURL),
              // Warm the window the next chat will ask for, so loading a model
              // is not undone by the first prompt's different `num_ctx`.
              let body = try? HarnessFormats.ollamaKeepAliveBody(
                  model: name,
                  keepAlive: keepAlive,
                  numContext: contextMode == .auto
                      ? max(ContextBudget.minimum, contextLimit)
                      : effectiveCeiling(for: preset)
              )
        else { return }
        loadingModel = name
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 300
        request.httpBody = body
        URLSession.shared.dataTask(with: request) { [weak self] _, response, error in
            guard let self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            DispatchQueue.main.async {
                self.loadingModel = nil
                if let error {
                    self.lastError = "Load failed: \(error.localizedDescription)"
                } else if !(200..<300).contains(status) {
                    self.lastError = "Load failed: HTTP \(status)"
                }
                self.refreshOllama()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { self.refreshLoaded() }
            }
        }.resume()
    }

}
