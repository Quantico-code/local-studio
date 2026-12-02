import Foundation

/// Where a displayed number came from. Every metric in the UI must declare this.
public enum MetricSource: String, Codable, Sendable, CaseIterable {
    /// Reported by the engine process (usage, timings, slot data).
    case engine
    /// Measured by Local Studio (clocks, process footprint, disk speed).
    case measured
    /// Estimated from a model, table or heuristic. Shown with "≈".
    case estimated

    public var explanation: String {
        switch self {
        case .engine: return "Reported by the engine"
        case .measured: return "Measured by Local Studio"
        case .estimated: return "Estimated"
        }
    }

    public var symbolName: String? {
        switch self {
        case .engine: return "cpu"
        case .measured: return "stopwatch"
        case .estimated: return nil
        }
    }
}
