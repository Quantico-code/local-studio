import Foundation

/// One owner for how hardware values are displayed. Missing values are shown as "—",
/// never as zero, so the UI distinguishes "unknown" from a real measurement.
public enum HardwareFormatting {
    public static func bandwidth(_ gigabytesPerSecond: Double?) -> String {
        guard let gigabytesPerSecond else { return "—" }
        return String(format: "%.0f GB/s", gigabytesPerSecond)
    }

    public static func bytes(_ value: UInt64?) -> String {
        guard let value else { return "—" }
        return ByteFormatting.string(bytes: value)
    }

    /// For a value the app measured itself; 0 means the probe failed, not "0 B".
    public static func measuredBytes(_ value: UInt64) -> String {
        value == 0 ? "—" : ByteFormatting.string(bytes: value)
    }
}
