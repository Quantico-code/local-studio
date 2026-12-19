import Foundation

/// Whether Quanti AI sizes the local context window itself or uses a fixed one.
enum ContextMode: String, Codable, CaseIterable, Identifiable {
    case auto
    case fixed

    var id: String { rawValue }

    var label: String {
        switch self {
        case .auto: return "Auto"
        case .fixed: return "Fixed"
        }
    }
}

/// Chooses the context window Quanti AI asks a local server to reserve.
///
/// Ollama allocates its KV cache from `num_ctx` when it loads a model, so one
/// large fixed window reserves memory a short chat never touches and can push
/// weights away from the fastest memory. Auto sizing measures the conversation
/// about to be sent and grows the window in coarse steps: a short chat keeps a
/// small cache, a long one gets more room, and the model reloads only when a step
/// is crossed instead of on every message. Estimates are calibrated from the
/// prompt-token counts the server reports, so the guess converges on the real
/// tokenizer.
enum ContextBudget {
    /// Never ask for less than this; smaller windows leave no room to answer.
    static let minimum = 2048

    /// Windows Quanti AI will request. Coarse on purpose: changing `num_ctx` makes a
    /// server reload the model, so each step should buy several turns.
    static let steps = [
        2048, 3072, 4096, 6144, 8192, 12288, 16384, 24576,
        32768, 49152, 65536, 98304, 131072, 196608, 262144,
        393216, 524288
    ]

    /// Room kept inside the same window for the reply.
    static let replyReserve = 768

    /// Slack for tokenizer drift. An under-estimate makes a server drop the
    /// oldest turns without saying so, which is worse than one step too much.
    static let safety = 1.25

    /// Framing tokens per chat message (role tag, separators).
    static let messageOverhead = 4
    static let requestOverhead = 8

    // MARK: - Estimation

    /// Rough token count for one string. Latin prose averages about four
    /// characters per token, CJK roughly one token per character, and symbols or
    /// punctuation closer to two characters per token.
    static func estimateTokens(_ text: String) -> Int {
        var latin = 0
        var wide = 0
        var other = 0
        for scalar in text.unicodeScalars {
            switch scalar.value {
            case 0..<0x80:
                latin += 1
            case 0x3040...0x30FF, 0x3400...0x9FFF, 0xAC00...0xD7AF,
                 0xF900...0xFAFF, 0xFF00...0xFFEF:
                wide += 1
            default:
                other += 1
            }
        }
        let tokens = Double(latin) / 3.8 + Double(wide) + Double(other) / 2.5
        return max(1, Int(tokens.rounded(.up)))
    }

    /// Estimated prompt size for a full request, including message framing.
    static func estimate(messages: [ChatTurn], calibration: Double = 1) -> Int {
        let body = messages.reduce(0) { total, turn in
            total + estimateTokens(turn.role) + estimateTokens(turn.content) + messageOverhead
        }
        let scaled = Double(body + requestOverhead) * clamp(calibration, 0.25, 4)
        return max(1, Int(scaled.rounded(.up)))
    }

    // MARK: - Window

    /// Smallest step that holds the prompt, the reserve and the reply, capped by
    /// `ceiling`. A ceiling between steps uses the step below it so the requested
    /// window is always one the app can explain.
    /// Tokens the window has to hold: the prompt with its safety margin plus
    /// room for the reply. One formula, so the window, the headroom and the
    /// overflow warning can never disagree.
    static func needed(_ required: Int) -> Int {
        Int((Double(max(0, required)) * safety).rounded(.up)) + replyReserve
    }

    /// The ceiling in force: never above the window the model card advertises.
    /// A larger KV cache than the model was trained for only spends memory, and
    /// on a small machine it can stop the model loading at all.
    static func capped(ceiling: Int, advertised: Int?) -> Int {
        guard ceiling > 0, let advertised, advertised > 0 else { return ceiling }
        return min(ceiling, advertised)
    }

    static func window(required: Int, ceiling: Int) -> Int {
        let cap = max(minimum, ceiling)
        let ceilingStep = steps.last { $0 <= cap } ?? minimum
        let chosen = steps.first { $0 >= needed(required) } ?? steps[steps.count - 1]
        return max(minimum, min(chosen, ceilingStep))
    }

    /// True when even the requested window cannot hold the conversation, so the
    /// server would start discarding the oldest turns.
    static func overflows(required: Int, window: Int) -> Bool {
        needed(required) > window
    }

    /// One line that fits a metric row: `8k · 512 headroom`.
    static func summary(required: Int, window: Int) -> String {
        guard required > 0 else { return label(window) + " reserved" }
        let headroom = max(0, window - needed(required))
        return "\(label(window)) · \(label(headroom)) headroom"
    }

    /// `512`, `2k`, `32k`, `1M`. Windows are powers of two, so the label uses
    /// binary units and only shows a decimal when it is not whole.
    static func label(_ tokens: Int) -> String {
        if tokens < 1_024 { return "\(tokens)" }
        if tokens < 1_048_576 {
            let thousands = Double(tokens) / 1_024
            return thousands == thousands.rounded()
                ? "\(Int(thousands))k"
                : String(format: "%.1fk", thousands)
        }
        let millions = Double(tokens) / 1_048_576
        return millions == millions.rounded()
            ? "\(Int(millions))M"
            : String(format: "%.1fM", millions)
    }

    // MARK: - Calibration

    /// Blends the previous factor with this request's measured ratio. A single
    /// odd prompt cannot swing the window, but a consistent bias is corrected
    /// within a few turns.
    static func calibrate(_ current: Double, actual: Int, estimated: Int) -> Double {
        guard actual > 0, estimated > 0 else { return current }
        let ratio = clamp(Double(actual) / Double(estimated), 0.5, 2)
        return clamp(current * 0.5 + ratio * 0.5, 0.25, 4)
    }

    private static func clamp(_ value: Double, _ low: Double, _ high: Double) -> Double {
        guard value.isFinite else { return low }
        return min(high, max(low, value))
    }
}
