import Foundation

/// Running a benchmark: start the chosen model on its engine, write QCIB's own
/// non-secret configuration, launch the official runner, and follow the session
/// state QCIB writes to disk.
extension QCIBStore {
    static let localKeyVariable = "QCIB_UNUSED"

    func choices(shop: ShopStore, harness: HarnessStore) -> [QCIBModelChoice] {
        shop.library(ollamaModels: harness.ollamaModels).compactMap { model in
            guard model.availabilityIssue == nil else { return nil }
            if model.engine != .ollama, !FileManager.default.fileExists(atPath: model.path) { return nil }
            return QCIBModelChoice(
                id: model.id, name: model.name, engine: model.engine,
                detail: model.variantLabel.isEmpty ? model.engine.rawValue : "\(model.engine.rawValue) · \(model.variantLabel)",
                installed: model
            )
        }
    }

    /// Everything a run needs is prepared here: the qcib runner, the container
    /// engine and the model's own server. Missing pieces are installed.
    func start(choice: QCIBModelChoice) {
        guard !phase.isActive else { return }
        error = nil
        report = nil
        assignments = []
        log = []
        reportHTMLPath = ""
        runningModel = choice.name
        phase = .preparing
        endpointNote = ""
        startedAt = Date()
        elapsed = 0
        statusLine = "Preparing QCIB…"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            guard let qcib = self.ensureRunner() else {
                DispatchQueue.main.async {
                    self.phase = .failed
                    self.error = self.install.label
                    self.statusLine = "The QCIB runner could not be installed."
                }
                return
            }
            guard self.ensureDockerEngine() != nil else {
                DispatchQueue.main.async {
                    self.phase = .failed
                    self.error = self.dockerState.label
                    self.statusLine = "The container engine is not ready."
                }
                return
            }
            self.begin(choice: choice, qcib: qcib)
        }
    }

    /// QCIB's own no-model plumbing check: the full pipeline (sandbox, hidden
    /// tests, scoring, report) with the bundled reference solutions. It is
    /// labelled a self-test everywhere and cannot be submitted as a result.
    func startSelfTest() {
        guard !phase.isActive else { return }
        error = nil
        report = nil
        assignments = []
        log = []
        reportHTMLPath = ""
        runningModel = "Self-test · no model"
        phase = .preparing
        endpointNote = ""
        startedAt = Date()
        elapsed = 0
        statusLine = "Preparing QCIB…"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            guard let qcib = self.ensureRunner() else {
                DispatchQueue.main.async {
                    self.phase = .failed
                    self.error = self.install.label
                }
                return
            }
            guard self.ensureDockerEngine() != nil else {
                DispatchQueue.main.async {
                    self.phase = .failed
                    self.error = self.dockerState.label
                }
                return
            }
            self.beginSelfTest(qcib: qcib)
        }
    }

    private func beginSelfTest(qcib: String) {
        statusLine = "Self-test running: reference solutions through the real sandbox."
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let outcome = self.run(qcib: qcib, arguments: ["run", "--harness", "mock"])
            DispatchQueue.main.sync { self.handleRunOutcome(outcome, qcib: qcib) }
        }
    }

    private func begin(choice: QCIBModelChoice, qcib: String) {
        statusLine = "Starting \(choice.name) on \(choice.engine.rawValue)…"
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            let started = self.ensureServer(for: choice.installed)
            guard let base = started.base else {
                DispatchQueue.main.async {
                    self.phase = .failed
                    self.error = started.error
                    self.statusLine = "The model did not start."
                }
                return
            }
            DispatchQueue.main.async { self.endpointNote = base }
            self.writeConfig(model: choice.name, endpoint: base)
            let outcome = self.runQCIB(qcib: qcib, model: choice.name, endpoint: base)
            DispatchQueue.main.sync { self.handleRunOutcome(outcome, qcib: qcib) }
        }
    }

    // MARK: - Model server

    private func ensureServer(for model: InstalledModel) -> (base: String?, error: String?) {
        switch model.engine {
        case .ollama:
            guard model.ollamaTag != nil else { return (nil, "This Ollama model has no tag.") }
            if !ollamaReachable() {
                guard let ollama = ensureOllama() else {
                    return (nil, "Ollama could not be installed. Install Homebrew, then press Run again.")
                }
                let log = root.appendingPathComponent("ollama.log")
                guard servers.launch(key: "qcib-ollama", executable: ollama, arguments: ["serve"], logURL: log) else {
                    return (nil, "Could not start Ollama: \(servers.logTail(logURL: log, bytes: 400))")
                }
                _ = waitFor(base: "http://127.0.0.1:11434", attempts: 40)
            }
            return ("http://127.0.0.1:11434/v1", nil)
        case .llama:
            guard let server = ensureLlamaServer() else {
                return (nil, "llama-server could not be installed. Install Homebrew (brew install llama.cpp), then press Run again.")
            }
            let port = 8089
            let log = root.appendingPathComponent("llama-server-\(port).log")
            let arguments = ["-m", model.path, "--host", "127.0.0.1", "--port", String(port),
                             "-c", "16384", "-n", "4096"]
            guard servers.launch(key: "qcib-llama", executable: server, arguments: arguments, logURL: log) else {
                return (nil, "Could not start llama-server.")
            }
            guard waitFor(base: "http://127.0.0.1:\(port)", attempts: 120) else {
                let tail = servers.logTail(logURL: log, bytes: 600)
                return (nil, "llama-server did not answer: \(tail.isEmpty ? "the model may not fit in memory." : tail)")
            }
            return ("http://127.0.0.1:\(port)/v1", nil)
        case .mlx:
            guard ShopServers.isAppleSilicon else { return (nil, "MLX runs on Apple Silicon only.") }
            guard let server = ensureMLX() else {
                return (nil, "MLX LM could not be installed. Check the network, then press Run again.")
            }
            let port = 8081
            let log = root.appendingPathComponent("mlx-server-\(port).log")
            let arguments = ["--model", model.path, "--host", "127.0.0.1", "--port", String(port)]
            guard servers.launch(key: "qcib-mlx", executable: server, arguments: arguments, logURL: log) else {
                return (nil, "Could not start mlx_lm.server.")
            }
            guard waitFor(base: "http://127.0.0.1:\(port)", attempts: 240) else {
                let tail = servers.logTail(logURL: log, bytes: 600)
                return (nil, "mlx_lm.server did not answer: \(tail.isEmpty ? "the model may need more memory." : tail)")
            }
            return ("http://127.0.0.1:\(port)/v1", nil)
        }
    }

    private func ollamaReachable() -> Bool {
        QCIBStore.runSync(executable: "/usr/bin/curl",
                          arguments: ["-fsS", "--max-time", "2", "http://127.0.0.1:11434/api/tags"],
                          timeout: 4).status == 0
    }

    private func waitFor(base: String, attempts: Int) -> Bool {
        for _ in 0..<max(1, attempts) {
            let outcome = QCIBStore.runSync(executable: "/usr/bin/curl",
                                            arguments: ["-fsS", "--max-time", "2", base + "/v1/models"],
                                            timeout: 4)
            if outcome.status == 0 { return true }
            Thread.sleep(forTimeInterval: 0.5)
        }
        return false
    }

    // MARK: - Configuration and the run

    /// QCIB stores only the variable name of a key, never a key. A local
    /// endpoint needs no key, so the name points at a variable left unset.
    private func writeConfig(model: String, endpoint: String) {
        let directory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".qcib")
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let text = """
        harness: openai-agent
        track: a
        model: \(model)
        endpoint: \(endpoint)
        api_key_env: \(Self.localKeyVariable)
        suite: pilot
        context: default
        repetitions: 1
        report_formats:
        - terminal
        - json
        - html
        exec_timeout: 600
        assignment_timeout: 1800
        memory_limit: 1g
        cpu_limit: '1.0'
        """
        try? text.write(to: directory.appendingPathComponent("config.yaml"), atomically: true, encoding: .utf8)
    }

    private func runQCIB(qcib: String, model: String, endpoint: String) -> (status: Int32, output: String) {
        run(qcib: qcib, arguments: ["run", "--harness", "openai-agent", "--track", "a",
                                    "--model", model, "--endpoint", endpoint])
    }

    private func run(qcib: String, arguments: [String]) -> (status: Int32, output: String) {
        knownSessions = Set(QCIBStore.listSessions())
        let process = Process()
        process.executableURL = URL(fileURLWithPath: qcib)
        process.arguments = arguments
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = HarnessStore.cliPath(existing: environment["PATH"]) + ":/Applications/OrbStack.app/Contents/MacOS/xbin"
        environment["NO_COLOR"] = "1"
        process.environment = environment
        process.standardInput = FileHandle.nullDevice
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty else { return }
            let text = String(decoding: data, as: UTF8.self)
            DispatchQueue.main.async { self?.ingest(text) }
        }
        self.process = process
        do {
            try process.run()
        } catch {
            return (-1, error.localizedDescription)
        }
        DispatchQueue.main.async { self.beginFollowing() }
        process.waitUntilExit()
        return (process.terminationStatus, "")
    }

    /// Follows the newest session QCIB creates: its state.json is rewritten
    /// after every stage, so assignment rows and then the report are real.
    private func beginFollowing() {
        phase = .running
        statusLine = "Assignments running inside the QCIB sandbox."
        let timer = Timer(timeInterval: 1.5, repeats: true) { [weak self] _ in self?.follow() }
        RunLoop.main.add(timer, forMode: .common)
        pollTimer = timer
        let clock = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            guard let started = self?.startedAt else { return }
            self?.elapsed = Date().timeIntervalSince(started)
        }
        RunLoop.main.add(clock, forMode: .common)
        elapsedTimer = clock
    }

    private func follow() {
        if sessionID == nil {
            let newest = Set(QCIBStore.listSessions()).subtracting(knownSessions).sorted().last
            if let newest { sessionID = newest }
        }
        guard let sessionID else { return }
        let stateFile = QCIBStore.sessionsRootURL.appendingPathComponent(sessionID).appendingPathComponent("state.json")
        guard let data = try? Data(contentsOf: stateFile),
              let progress = QCIBReport.progress(data) else { return }
        assignments = progress.assignments
        runningModel = progress.report.model.isEmpty ? runningModel : progress.report.model
        let finished = assignments.filter(\.isFinished).count
        if !assignments.isEmpty && finished < assignments.count {
            statusLine = "\(finished) of \(assignments.count) assignments finished."
        }
        if finished == assignments.count, !assignments.isEmpty, process?.isRunning == true {
            phase = .scoring
            statusLine = "Writing the report…"
        }
    }

    private func ingest(_ text: String) {
        lineBuffer += text
        while let cut = lineBuffer.firstIndex(where: { $0 == "\n" || $0 == "\r" }) {
            let line = String(lineBuffer[..<cut])
            lineBuffer.removeSubrange(lineBuffer.startIndex...cut)
            append(line)
        }
    }

    private func append(_ raw: String) {
        let line = raw.replacingOccurrences(of: "\u{1B}\\[[0-9;]*[A-Za-z]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !line.isEmpty else { return }
        log.append(line)
        if log.count > 300 { log.removeFirst(log.count - 300) }
    }

    private func handleRunOutcome(_ outcome: (status: Int32, output: String), qcib: String) {
        pollTimer?.invalidate(); pollTimer = nil
        elapsedTimer?.invalidate(); elapsedTimer = nil
        process = nil
        follow()
        guard let sessionID else {
            phase = .failed
            error = "QCIB did not create a session. \(log.suffix(3).joined(separator: " "))"
            statusLine = "No session was recorded."
            return
        }
        if let parsed = loadReport(sessionID: sessionID, qcib: qcib) {
            report = parsed
            assignments = parsed.assignments
            _ = QCIBStore.runSync(executable: qcib, arguments: ["report", sessionID], timeout: 120)
            let html = QCIBStore.sessionsRootURL.appendingPathComponent(sessionID)
                .appendingPathComponent("reports/\(sessionID)-report.html")
            reportHTMLPath = FileManager.default.fileExists(atPath: html.path) ? html.path : ""
            phase = .finished
            statusLine = parsed.overall == nil
                ? "Session finished without a score."
                : "Overall \(Self.score(parsed.overall)) / 100 · \(parsed.completed) of \(parsed.assignments.count) assignments completed."
            if outcome.status != 0 {
                error = "QCIB exited with status \(outcome.status). The report above is the session's own state."
            }
        } else {
            phase = .failed
            error = "QCIB finished but its report could not be read. \(log.suffix(3).joined(separator: " "))"
        }
    }

    /// Asks the installed QCIB for the canonical JSON report of this session.
    private func loadReport(sessionID: String, qcib: String) -> QCIBReport? {
        guard let python = pythonPath else { return nil }
        let outcome = QCIBStore.runSync(
            executable: python,
            arguments: ["-c", Self.reportScript, sessionID],
            timeout: 120
        )
        guard outcome.status == 0, let index = outcome.output.firstIndex(of: "{") else { return nil }
        let json = String(outcome.output[index...])
        guard let data = json.data(using: String.Encoding.utf8) else { return nil }
        return QCIBReport.parse(data)
    }

    func cancel() {
        process?.terminate()
        process = nil
        pollTimer?.invalidate(); pollTimer = nil
        elapsedTimer?.invalidate(); elapsedTimer = nil
        phase = .idle
        statusLine = "Run stopped."
    }

    static func sessionsRoot() -> URL { sessionsRootURL }
    static let sessionsRootURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".qcib/sessions")

    static func listSessions() -> [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: sessionsRootURL.path)) ?? []
    }

    static func score(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.1f", value)
    }

    static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }
}
