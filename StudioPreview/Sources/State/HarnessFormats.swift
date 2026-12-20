import Foundation

struct ChatTurn: Codable, Equatable {
    let role: String
    let content: String
}

enum HarnessEvent: Equatable {
    case text(String)
    /// Authoritative final text for harnesses that send it separately.
    case finalText(String)
    case usage(tokens: Int, seconds: Double?, promptTokens: Int?)
    case done
}

/// Pure encoders and parsers for the four wire formats Quanti AI speaks. Kept free
/// of networking so the headless harness can check every shape against fixtures.
enum HarnessFormats {
    // MARK: - Endpoints

    static func normalizedBase(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        while value.hasSuffix("/") { value.removeLast() }
        return value
    }

    static func chatEndpoint(preset: HarnessPreset, base: String) -> URL? {
        let value = normalizedBase(base)
        guard !value.isEmpty, preset.transport == .http else { return nil }
        if preset.id == "ollama" { return URL(string: value + "/api/chat") }
        if value.hasSuffix("/chat/completions") { return URL(string: value) }
        if preset.id == "deepseek" { return URL(string: value + "/chat/completions") }
        if value.hasSuffix("/v1") { return URL(string: value + "/chat/completions") }
        return URL(string: value + "/v1/chat/completions")
    }

    static func modelEndpoints(preset: HarnessPreset, base: String) -> [URL] {
        let value = normalizedBase(base)
        guard !value.isEmpty, preset.transport == .http else { return [] }
        if preset.id == "ollama" { return [URL(string: value + "/api/tags")].compactMap { $0 } }
        if value.hasSuffix("/v1") {
            return [URL(string: value + "/models")].compactMap { $0 }
        }
        return [
            URL(string: value + "/v1/models"),
            URL(string: value + "/models")
        ].compactMap { $0 }
    }

    static func ollamaPSURL(base: String) -> URL? {
        URL(string: normalizedBase(base) + "/api/ps")
    }

    static func ollamaGenerateURL(base: String) -> URL? {
        URL(string: normalizedBase(base) + "/api/generate")
    }

    static func modelsURL(preset: HarnessPreset, base: String) -> URL? {
        modelEndpoints(preset: preset, base: base).first
    }

    // MARK: - Requests

    static func ollamaChatBody(
        model: String,
        messages: [ChatTurn],
        keepAlive: String = "15m",
        numContext: Int = 8192
    ) throws -> Data {
        let payload: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "stream": true,
            "keep_alive": keepAlive,
            "options": ["temperature": 0.7, "num_ctx": numContext]
        ]
        return try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    }

    static func openAIChatBody(model: String, messages: [ChatTurn]) throws -> Data {
        let payload: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "stream": true,
            "temperature": 0.7
        ]
        return try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    }

    /// Loading through this endpoint also warms the window Quanti AI will chat with,
    /// so a Load does not get undone by the first prompt's different `num_ctx`.
    static func ollamaKeepAliveBody(
        model: String,
        keepAlive: Any,
        numContext: Int? = nil
    ) throws -> Data {
        var payload: [String: Any] = [
            "model": model,
            "keep_alive": keepAlive,
            "stream": false
        ]
        if let numContext { payload["options"] = ["num_ctx": numContext] }
        return try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    }

    // MARK: - Streaming parsers

    static func parseOllamaLine(_ line: String) -> [HarnessEvent] {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }

        var events: [HarnessEvent] = []
        if let message = object["message"] as? [String: Any],
           let content = message["content"] as? String,
           !content.isEmpty {
            events.append(.text(content))
        }
        if object["done"] as? Bool == true {
            let tokens = integer(object["eval_count"])
            let promptTokens = integer(object["prompt_eval_count"])
            let duration = number(object["eval_duration"]).map { $0 / 1_000_000_000 }
            events.append(.usage(tokens: tokens, seconds: duration, promptTokens: promptTokens))
            events.append(.done)
        }
        return events
    }

    static func parseOpenAILine(_ line: String) -> [HarnessEvent] {
        var payload = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !payload.isEmpty, !payload.hasPrefix(":") else { return [] }
        if payload.hasPrefix("data:") {
            payload = String(payload.dropFirst(5)).trimmingCharacters(in: .whitespaces)
        }
        if payload == "[DONE]" { return [.done] }
        guard let data = payload.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }

        var events: [HarnessEvent] = []
        if let choices = object["choices"] as? [[String: Any]],
           let first = choices.first {
            if let delta = first["delta"] as? [String: Any],
               let content = delta["content"] as? String,
               !content.isEmpty {
                events.append(.text(content))
            } else if let text = first["text"] as? String, !text.isEmpty {
                events.append(.text(text))
            }
            if let finish = first["finish_reason"] as? String, !finish.isEmpty {
                events.append(.done)
            }
        }
        if let usage = object["usage"] as? [String: Any] {
            events.append(.usage(
                tokens: integer(usage["completion_tokens"]),
                seconds: nil,
                promptTokens: integer(usage["prompt_tokens"])
            ))
        }
        return events
    }

    /// Pi's JSONL mode sends delta-only `message_update` records and an
    /// authoritative `message_end`. We render deltas and keep the final message
    /// as a fallback for versions that omit deltas.
    static func parsePiLine(_ line: String) -> [HarnessEvent] {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }

        let type = object["type"] as? String ?? ""
        if type == "message_update", let delta = findTextDelta(object), !delta.isEmpty {
            return [.text(delta)]
        }
        if type == "message_end", let message = object["message"] as? [String: Any] {
            var events: [HarnessEvent] = []
            // The settled message reports measured usage, so the transcript can
            // show real token counts instead of wall time alone.
            if let usage = message["usage"] as? [String: Any], integer(usage["output"]) > 0 {
                events.append(.usage(
                    tokens: integer(usage["output"]), seconds: nil, promptTokens: integer(usage["input"])
                ))
            }
            if let content = message["content"],
               let text = textContent(content),
               !text.isEmpty {
                events.append(.finalText(text))
            }
            return events
        }
        return []
    }

    /// DeepSeek Harness NDJSON exposes committed assistant text as `text`
    /// events; tool traffic is left out of the transcript.
    static func parseDshLine(_ line: String) -> [HarnessEvent] {
        let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let data = trimmed.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return [] }
        let type = object["type"] as? String ?? ""
        // A finished step reports the tokens it measured; the turn's text comes
        // before it, so the counts arrive with the answer they describe.
        if type == "status", object["phase"] as? String == "step_end",
           let usage = object["usage"] as? [String: Any] {
            return [.usage(
                tokens: integer(usage["outputTokens"]),
                seconds: nil,
                promptTokens: integer(usage["inputTokens"])
            )]
        }
        guard let text = object["text"] as? String, !text.isEmpty else { return [] }
        switch type {
        case "text":
            return [.text(text)]
        case "final":
            // Some preview builds skip per-token events and only send the answer.
            return [.finalText(text)]
        default:
            return []
        }
    }

    /// Optional bearer auth shared by every OpenAI-compatible HTTP route.
    static func bearerHeaders(apiKey: String?) -> [String: String] {
        guard let key = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty else {
            return [:]
        }
        return ["Authorization": "Bearer \(key)"]
    }

    // MARK: - CLI

    static func cliArguments(preset: HarnessPreset, prompt: String, model: String) -> [String] {
        switch preset.id {
        case "pi":
            var args = ["--mode", "json"]
            if !model.isEmpty { args += ["--model", model] }
            args.append(prompt)
            return args
        case "deepseek-harness":
            return ["--profile", "headless", "--json", prompt]
        case "omp":
            var args: [String] = []
            if !model.isEmpty { args += ["--model", model] }
            args += ["-p", prompt]
            return args
        case "freebuff":
            var args: [String] = []
            if !model.isEmpty { args += ["--model", model] }
            args += ["-p", prompt]
            return args
        default:
            return [prompt]
        }
    }

    static func cliCommandPreview(preset: HarnessPreset, prompt: String, model: String) -> String {
        let args = cliArguments(preset: preset, prompt: prompt, model: model)
        let executable = preset.executable ?? preset.id
        return ([executable] + args)
            .map { $0.contains(" ") ? "\"\($0)\"" : $0 }
            .joined(separator: " ")
    }

    static func requestPreview(
        preset: HarnessPreset,
        config: HarnessConfig,
        numContext: Int? = nil
    ) -> String {
        let model = config.model.isEmpty ? "<choose a model>" : config.model
        switch preset.format {
        case .ollama:
            let window = numContext.map { String($0) } ?? "<sized per turn>"
            return """
            POST \(normalizedBase(config.baseURL))/api/chat
            {"model":"\(model)","messages":[…],"stream":true,"keep_alive":"15m","options":{"temperature":0.7,"num_ctx":\(window)}}
            → NDJSON · message.content · eval_count / eval_duration
            """
        case .openAI:
            let url = chatEndpoint(preset: preset, base: config.baseURL)?.absoluteString ?? "—"
            return """
            POST \(url)
            {"model":"\(model)","messages":[…],"stream":true}
            → SSE · choices[0].delta.content · usage
            """
        case .piJSONL:
            return cliCommandPreview(preset: preset, prompt: "…", model: model) + "\n→ JSONL · message_update.text_delta · message_end"
        case .dshNDJSON:
            return cliCommandPreview(preset: preset, prompt: "…", model: model) + "\n→ NDJSON · text events · final"
        case .plainText:
            return cliCommandPreview(preset: preset, prompt: "…", model: model) + "\n→ stdout"
        }
    }

    // MARK: - Model lists

    static func parseOllamaTags(_ data: Data) -> [OllamaModel] {
        (try? JSONDecoder().decode(OllamaTagsResponse.self, from: data))?.models ?? []
    }

    static func parseOllamaPS(_ data: Data) -> [OllamaLoadedModel] {
        (try? JSONDecoder().decode(OllamaPSResponse.self, from: data))?.models ?? []
    }

    static func parseOpenAIModels(_ data: Data) -> [String] {
        (try? JSONDecoder().decode(OpenAIModelsResponse.self, from: data))?
            .data.map(\.id) ?? []
    }

    // MARK: - Helpers

    private static func integer(_ value: Any?) -> Int {
        if let number = value as? NSNumber { return number.intValue }
        if let int = value as? Int { return int }
        return 0
    }

    private static func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        if let double = value as? Double { return double }
        return nil
    }

    private static func findTextDelta(_ value: Any) -> String? {
        if let dictionary = value as? [String: Any] {
            if (dictionary["type"] as? String) == "text_delta",
               let delta = dictionary["delta"] as? String {
                return delta
            }
            if let delta = dictionary["text_delta"] as? String { return delta }
            for nested in dictionary.values {
                if let found = findTextDelta(nested) { return found }
            }
        } else if let array = value as? [Any] {
            for nested in array {
                if let found = findTextDelta(nested) { return found }
            }
        }
        return nil
    }

    private static func textContent(_ value: Any) -> String? {
        if let text = value as? String { return text }
        if let blocks = value as? [[String: Any]] {
            let parts = blocks.compactMap { block -> String? in
                guard (block["type"] as? String) == "text" else { return nil }
                return block["text"] as? String
            }
            return parts.isEmpty ? nil : parts.joined()
        }
        return nil
    }
}
