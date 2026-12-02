import Foundation

/// Deterministic, locale-independent byte formatting. Used for every memory, disk and
/// model-size number so tests can assert exact strings.
public enum ByteFormatting {
    private static let units = ["B", "KB", "MB", "GB", "TB", "PB"]

    public static func string(bytes: UInt64) -> String {
        guard bytes >= 1024 else { return "\(bytes) B" }
        var value = Double(bytes)
        var unit = 0
        while value >= 1024, unit < units.count - 1 {
            value /= 1024
            unit += 1
        }
        let rounded = (value * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return "\(Int(rounded)) \(units[unit])"
        }
        return String(format: "%.1f", rounded) + " " + units[unit]
    }

    public static func string(gigabytes: Double) -> String {
        let rounded = (gigabytes * 10).rounded() / 10
        if rounded == rounded.rounded() {
            return "\(Int(rounded)) GB"
        }
        return String(format: "%.1f GB", rounded)
    }
}
