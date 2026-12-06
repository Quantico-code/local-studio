import Combine
import Foundation

extension HarnessStore {

    // MARK: - Chat

    /// Returns the number of tokens that count as prompt context, when known.
    func send(
        messages: [ChatTurn],
        onPhase: @escaping (ChatPhase) -> Void,
        onDelta: @escaping (String) -> Void,
        onUsage: @escaping (Int, Double?, Int?) -> Void,
        onDone: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) {
        guard !isSample, let preset = activePreset else {
            onError("Choose a harness in Harnesses, or switch to the offline sample.")
            return
        }
        cancel()
        let token = UUID()
        generation = token
        lastError = nil
        isRunning = true
        onPhase(.engine)

        if preset.isCLI {
            sendCLI(preset: preset, token: token, prompt: messages.last?.content ?? "",
                    onPhase: onPhase, onDelta: onDelta, onUsage: onUsage, onDone: onDone, onError: onError)
            return
        }
        sendHTTP(preset: preset, token: token, messages: messages,
                 onPhase: onPhase, onDelta: onDelta, onUsage: onUsage, onDone: onDone, onError: onError)
    }

    private func sendHTTP(
        preset: HarnessPreset,
        token: UUID,
        messages: [ChatTurn],
        onPhase: @escaping (ChatPhase) -> Void,
        onDelta: @escaping (String) -> Void,
        onUsage: @escaping (Int, Double?, Int?) -> Void,
        onDone: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) {
        let config = config(for: preset)
        let model = activeModelForRequest(preset: preset, config: config)
        guard !model.isEmpty else {
            finishWithError("Choose a model for \(preset.name).")
            onError("Choose a model for \(preset.name).")
            return
        }
        if preset.requiresKey && !hasKey(for: preset) {
            let message = "Add a \(preset.name) API key in Harnesses."
            finishWithError(message)
            onError(message)
            return
        }
        guard let endpoint = HarnessFormats.chatEndpoint(preset: preset, base: config.baseURL) else {
            let message = "The \(preset.name) base URL is not valid."
            finishWithError(message)
            onError(message)
            return
        }

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 900
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        for (name, value) in HarnessFormats.bearerHeaders(apiKey: apiKey(for: preset)) {
            request.setValue(value, forHTTPHeaderField: name)
        }
        // Size the window before sending: auto grows it with the conversation.
        let window = planContext(for: messages, preset: preset)
        let promptEstimate = contextEstimate
        let encoded: Data?
        switch preset.format {
        case .ollama:
            encoded = try? HarnessFormats.ollamaChatBody(
                model: model, messages: messages, numContext: window
            )
        default:
            encoded = try? HarnessFormats.openAIChatBody(model: model, messages: messages)
        }
        guard let encoded else {
            finishWithError("Could not encode the request.")
            onError("Could not encode the request.")
            return
        }
        request.httpBody = encoded

        var sawText = false
        var finalFallback = ""
        var firstToken = false
        let run = HarnessHTTPRun(
            request: request,
            parser: parser(for: preset),
            onEvents: { [weak self] events in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    for event in events {
                        switch event {
                        case .text(let text):
                            if !firstToken {
                                firstToken = true
                                onPhase(.firstToken)
                            }
                            sawText = true
                            onPhase(.write)
                            onDelta(text)
                        case .finalText(let text):
                            finalFallback = text
                        case .usage(let tokens, let seconds, let promptTokens):
                            self.recordPromptUsage(actual: promptTokens, estimated: promptEstimate)
                            onUsage(tokens, seconds, promptTokens)
                        case .done:
                            break
                        }
                    }
                }
            },
            onFailure: { [weak self] message in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    // A build that only sends the final answer should still show
                    // it before the transport failure is reported.
                    if let trailing = HarnessStore.trailingText(finalFallback: finalFallback, sawText: sawText) {
                        firstToken = true
                        sawText = true
                        onPhase(.write)
                        onDelta(trailing)
                    }
                    self.isRunning = false
                    self.run = nil
                    self.lastError = message
                    onError(self.friendly(message, preset: preset))
                }
            },
            onComplete: { [weak self] in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    if !sawText, !finalFallback.isEmpty {
                        let text = finalFallback
                        onPhase(.firstToken)
                        sawText = true
                        onPhase(.write)
                        onDelta(text)
                    }
                    self.isRunning = false
                    self.run = nil
                    if sawText || !finalFallback.isEmpty {
                        onDone()
                    } else {
                        let message = "\(preset.name) returned no text."
                        self.lastError = message
                        onError(message)
                    }
                }
            }
        )
        self.run = run
        onPhase(.load)
        run.start()
    }

    private func sendCLI(
        preset: HarnessPreset,
        token: UUID,
        prompt: String,
        onPhase: @escaping (ChatPhase) -> Void,
        onDelta: @escaping (String) -> Void,
        onUsage: @escaping (Int, Double?, Int?) -> Void,
        onDone: @escaping () -> Void,
        onError: @escaping (String) -> Void
    ) {
        guard let executable = resolvedExecutable(for: preset) else {
            let message = "\(preset.executable ?? preset.name) is not installed. \(preset.install)"
            finishWithError(message)
            onError(message)
            return
        }
        let config = config(for: preset)
        var environment = ProcessInfo.processInfo.environment
        environment["PATH"] = Self.cliPath(existing: environment["PATH"])
        if preset.id == "pi" { environment["PI_SKIP_VERSION_CHECK"] = "1" }
        for (name, value) in Self.cliEnvironment(preset: preset, apiKey: apiKey(for: preset)) {
            environment[name] = value
        }
        let args = HarnessFormats.cliArguments(preset: preset, prompt: prompt, model: config.model)
        var sawText = false
        var finalFallback = ""
        var firstToken = false
        let run = HarnessCLIRun(
            executable: executable,
            arguments: args,
            environment: environment,
            workingDirectory: config.workingDirectory,
            parseLines: preset.format == .piJSONL || preset.format == .dshNDJSON,
            parser: parser(for: preset),
            onEvents: { [weak self] events in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    for event in events {
                        switch event {
                        case .text(let text):
                            if !firstToken {
                                firstToken = true
                                onPhase(.firstToken)
                            }
                            sawText = true
                            onPhase(.write)
                            onDelta(text)
                        case .finalText(let text):
                            finalFallback = text
                        case .usage(let tokens, let seconds, let promptTokens):
                            onUsage(tokens, seconds, promptTokens)
                        case .done:
                            break
                        }
                    }
                }
            },
            onFailure: { [weak self] message in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    // A build that only sends the final answer should still show
                    // it, whether or not the process then exits cleanly.
                    if let trailing = HarnessStore.trailingText(finalFallback: finalFallback, sawText: sawText) {
                        firstToken = true
                        sawText = true
                        onPhase(.write)
                        onDelta(trailing)
                    }
                    // A CLI can exit non-zero after a valid answer (dsh does on
                    // max-tokens), so text that already streamed is completed.
                    let outcome = self.cliFinish(message: message, sawText: sawText, preset: preset)
                    self.isRunning = false
                    self.run = nil
                    if let note = outcome.note { self.lastError = note }
                    if outcome.completed {
                        onDone()
                    } else {
                        onError(outcome.note ?? message)
                    }
                }
            },
            onComplete: { [weak self] in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    if !sawText, !finalFallback.isEmpty {
                        firstToken = true
                        sawText = true
                        onPhase(.write)
                        onDelta(finalFallback)
                    }
                    self.isRunning = false
                    self.run = nil
                    if sawText {
                        onDone()
                    } else {
                        let message = "\(preset.name) returned no text."
                        self.lastError = message
                        onError(message)
                    }
                }
            }
        )
        self.run = run
        onPhase(.load)
        do {
            try run.start()
        } catch {
            self.run = nil
            finishWithError("Could not start \(preset.executable ?? preset.name): \(error.localizedDescription)")
            onError("Could not start \(preset.executable ?? preset.name): \(error.localizedDescription)")
        }
    }

    func cancel() {
        generation = UUID()
        run?.cancel()
        run = nil
        isRunning = false
    }

}
