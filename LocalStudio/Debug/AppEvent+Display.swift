import Foundation
import LocalStudioCore

/// Compact, human-readable summaries for the diagnostics event log. Kept out of the
/// core event types so the event model stays free of presentation choices.
extension AppEvent {
    var symbolName: String {
        switch self {
        case .engineState: return "power"
        case .downloadProgress: return "arrow.down.circle"
        case .modelLoadProgress: return "square.stack.3d.up"
        case .promptProgress: return "text.alignleft"
        case .firstToken: return "sparkles"
        case .token(let event): return event.kind == .reasoning ? "brain" : "text.bubble"
        case .toolCall: return "wrench.and.screwdriver"
        case .usage: return "chart.bar"
        case .jobProgress: return "gearshape.2"
        case .blenderSceneChanged: return "cube.transparent"
        case .error: return "exclamationmark.triangle"
        case .hardwareScanned: return "cpu"
        }
    }

    var displayDescription: String {
        switch self {
        case .engineState(let event):
            var text = "\(event.engineID): \(event.state.rawValue)"
            if let detail = event.detail { text += " · \(detail)" }
            return text

        case .downloadProgress(let event):
            var text = "\(event.displayName): \(ByteFormatting.string(bytes: event.bytesReceived))"
            if let total = event.bytesTotal {
                text += " of \(ByteFormatting.string(bytes: total))"
            }
            if let rate = event.bytesPerSecond {
                text += String(format: " · %.1f MB/s", rate / 1_048_576)
            }
            return text

        case .modelLoadProgress(let event):
            var text = "Loading \(event.modelID)"
            if let fraction = event.fraction {
                text += String(format: " · %.0f%%", fraction * 100)
            }
            if let loaded = event.bytesLoaded {
                text += " · \(ByteFormatting.string(bytes: loaded))"
            }
            return text

        case .promptProgress(let event):
            if let total = event.totalTokens {
                return "Prompt: \(event.processedTokens) / \(total) tokens"
            }
            return "Prompt: \(event.processedTokens) tokens"

        case .firstToken(let event):
            return String(format: "First token: %.2f s", event.seconds)

        case .token(let event):
            let text = event.text
                .replacingOccurrences(of: "\n", with: "⏎")
                .trimmingCharacters(in: .whitespaces)
            return "\(event.kind.rawValue) #\(event.index): \(text.prefix(40))"

        case .toolCall(let event):
            var text = "\(event.toolName) \(event.phase.rawValue)"
            if let duration = event.durationSeconds {
                text += String(format: " · %.2f s", duration)
            }
            return text

        case .usage(let event):
            return "Usage: \(event.promptTokens) in / \(event.completionTokens) out"

        case .jobProgress(let event):
            return "\(event.kind.rawValue) job: step \(event.step) of \(event.totalSteps)"

        case .blenderSceneChanged(let event):
            return "Blender: \(event.changedObjects) objects · \(event.summary)"

        case .error(let event):
            return "\(event.domain): \(event.message)"

        case .hardwareScanned(let snapshot):
            return "Hardware: \(snapshot.displaySummary)"
        }
    }
}
