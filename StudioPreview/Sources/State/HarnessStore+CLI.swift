import Foundation

/// How Quanti AI reads and finishes a CLI harness run. A CLI owns its provider
/// route, working directory and exit codes, so the app translates what it prints
/// instead of guessing at a network it never sees.
extension HarnessStore {
    func friendly(_ message: String, preset: HarnessPreset) -> String {
        // Only an HTTP route has an address worth naming. A CLI harness is
        // reached through its executable, which its own message already names.
        let unreachable = message.contains("Could not connect") || message.contains("connection")
        if unreachable, preset.transport == .http {
            return "\(preset.name) is not reachable at \(config(for: preset).baseURL). \(preset.install)"
        }
        if let hint = Self.explain(message, preset: preset) { return hint }
        return message
    }

    /// Turns a harness's opaque exit text into the one thing that explains it.
    /// oh-my-pi routes its built-in `ollama/` provider through the OpenAI
    /// Responses API, which Ollama only serves from 0.13.3; older servers answer
    /// with a bare `404 page not found`, which reads like a wrong address rather
    /// than a version gap. Returns nil when the message needs no translation.
    static func explain(_ message: String, preset: HarnessPreset) -> String? {
        guard preset.id == "omp", message.contains("404") else { return nil }
        return "\(preset.name) got a 404 from Ollama. Its built-in ollama/ route "
            + "uses the OpenAI Responses API, which needs Ollama 0.13.3 or newer. "
            + "On an older server, add a provider with api: openai-completions and "
            + "baseUrl: http://127.0.0.1:11434/v1 to ~/.omp/agent/models.yml, then "
            + "choose that provider here (e.g. ollama-chat/qwen3:4b)."
    }

    /// The text to emit before a failure is reported. A harness that only sends
    /// its final answer still gets that answer into the transcript, and text that
    /// already streamed is never duplicated.
    static func trailingText(finalFallback: String, sawText: Bool) -> String? {
        sawText || finalFallback.isEmpty ? nil : finalFallback
    }

    /// How a finished CLI run is reported. Text that already streamed is never
    /// replaced by an exit banner: dsh exits 1 on `max-tokens` after a valid
    /// answer, so the reply stands and the exit detail stays as `lastError`.
    func cliFinish(message: String, sawText: Bool, preset: HarnessPreset)
        -> (completed: Bool, note: String?) {
        let note = friendly(message, preset: preset)
        return sawText ? (true, note) : (false, note)
    }

    /// Extra environment a CLI harness needs. dsh reads its provider credential
    /// from the variable its own settings name, and a local Ollama route there
    /// conventionally uses OLLAMA_API_KEY, so the key Quanti AI holds is exported
    /// under both names.
    static func cliEnvironment(preset: HarnessPreset, apiKey: String?) -> [String: String] {
        guard let key = apiKey?.trimmingCharacters(in: .whitespacesAndNewlines), !key.isEmpty else {
            return [:]
        }
        switch preset.id {
        case "deepseek-harness": return ["DEEPSEEK_API_KEY": key, "OLLAMA_API_KEY": key]
        default: return [:]
        }
    }
}
