import Foundation

public struct ChatTurn: Codable, Sendable, Equatable {
    public var role: String
    public var content: String

    public init(role: String, content: String) {
        self.role = role
        self.content = content
    }
}

public struct GenerationOptions: Sendable, Equatable {
    public var temperature: Double
    public var topP: Double
    public var topK: Int?
    public var maxTokens: Int
    public var reasoningEffort: String?
    public var enableThinking: Bool?
    public var preserveThinking: Bool?
    public var includeUsage: Bool

    public init(
        temperature: Double = 1.0,
        topP: Double = 0.95,
        topK: Int? = 20,
        maxTokens: Int = 4_096,
        reasoningEffort: String? = nil,
        enableThinking: Bool? = nil,
        preserveThinking: Bool? = nil,
        includeUsage: Bool = true
    ) {
        self.temperature = temperature
        self.topP = topP
        self.topK = topK
        self.maxTokens = maxTokens
        self.reasoningEffort = reasoningEffort
        self.enableThinking = enableThinking
        self.preserveThinking = preserveThinking
        self.includeUsage = includeUsage
    }
}

public enum GenerationDelta: Sendable, Equatable {
    case content(String)
    case reasoning(String)
    case usage(UsageEvent)
    case finished(reason: String?)
}

/// Minimal OpenAI-compatible SSE client. It is deliberately protocol-level: the
/// engine owns tokenisation and sampling, while this client parses the stream and
/// leaves persistence, retries and UI to the app.
public struct OpenAIClient: Sendable {
    private let baseURL: URL
    private let apiKey: String?

    public init(baseURL: URL, apiKey: String?) {
        self.baseURL = baseURL
        self.apiKey = apiKey
    }

    public func stream(
        requestID: UUID,
        model: String,
        messages: [ChatTurn],
        options: GenerationOptions
    ) -> AsyncThrowingStream<GenerationDelta, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await run(
                        requestID: requestID,
                        model: model,
                        messages: messages,
                        options: options,
                        continuation: continuation
                    )
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish(throwing: CancellationError())
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func run(
        requestID: UUID,
        model: String,
        messages: [ChatTurn],
        options: GenerationOptions,
        continuation: AsyncThrowingStream<GenerationDelta, Error>.Continuation
    ) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("chat/completions"))
        request.httpMethod = "POST"
        request.timeoutInterval = 600
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        if let apiKey, !apiKey.isEmpty {
            request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        }

        var body: [String: Any] = [
            "model": model,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "stream": true,
            "temperature": options.temperature,
            "top_p": options.topP,
            "max_tokens": options.maxTokens
        ]
        if let topK = options.topK {
            body["top_k"] = topK
        }
        if let effort = options.reasoningEffort {
            body["reasoning_effort"] = effort
        }
        var template: [String: Any] = [:]
        if let thinking = options.enableThinking {
            template["enable_thinking"] = thinking
        }
        if let preserve = options.preserveThinking {
            template["preserve_thinking"] = preserve
        }
        if !template.isEmpty {
            body["chat_template_kwargs"] = template
        }
        if options.includeUsage {
            body["stream_options"] = ["include_usage": true]
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [])

        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw EngineError.httpStatus(-1, "No HTTP response")
        }
        guard (200..<300).contains(http.statusCode) else {
            var text = ""
            for try await line in bytes.lines {
                text.append(line)
                if text.count > 4_000 { break }
            }
            throw EngineError.httpStatus(http.statusCode, text)
        }

        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = String(line.dropFirst(5)).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" { break }
            guard let data = payload.data(using: .utf8) else { continue }

            let chunk = try JSONDecoder().decode(StreamChunk.self, from: data)
            if let usage = chunk.usage {
                continuation.yield(.usage(usage.event(requestID: requestID)))
            }
            guard let choice = chunk.choices.first else { continue }
            if let reasoning = choice.delta.reasoningContent ?? choice.delta.reasoning, !reasoning.isEmpty {
                continuation.yield(.reasoning(reasoning))
            }
            if let content = choice.delta.content, !content.isEmpty {
                continuation.yield(.content(content))
            }
            if let finish = choice.finishReason {
                continuation.yield(.finished(reason: finish))
            }
        }
    }
}

private struct StreamChunk: Decodable {
    struct Choice: Decodable {
        struct Delta: Decodable {
            var content: String?
            var reasoningContent: String?
            var reasoning: String?

            enum CodingKeys: String, CodingKey {
                case content
                case reasoningContent = "reasoning_content"
                case reasoning
            }
        }

        var delta: Delta
        var finishReason: String?

        enum CodingKeys: String, CodingKey {
            case delta
            case finishReason = "finish_reason"
        }
    }

    var choices: [Choice]
    var usage: StreamUsage?
}

private struct StreamUsage: Decodable {
    struct Details: Decodable {
        var cachedTokens: Int?
        var reasoningTokens: Int?

        enum CodingKeys: String, CodingKey {
            case cachedTokens = "cached_tokens"
            case reasoningTokens = "reasoning_tokens"
        }
    }

    var promptTokens: Int?
    var completionTokens: Int?
    var promptDetails: Details?
    var completionDetails: Details?

    enum CodingKeys: String, CodingKey {
        case promptTokens = "prompt_tokens"
        case completionTokens = "completion_tokens"
        case promptDetails = "prompt_tokens_details"
        case completionDetails = "completion_tokens_details"
    }

    func event(requestID: UUID) -> UsageEvent {
        UsageEvent(
            requestID: requestID,
            promptTokens: promptTokens ?? 0,
            cachedTokens: promptDetails?.cachedTokens ?? 0,
            completionTokens: completionTokens ?? 0,
            reasoningTokens: completionDetails?.reasoningTokens ?? 0
        )
    }
}
