import Foundation

/// Memory bandwidth per Apple chip family, used only for labelled estimates.
///
/// Values are Apple's published unified-memory bandwidth figures. Chips that are not
/// listed return `nil` so the UI shows "—" instead of inventing a number. M3 Max and
/// M4 Max ship in two bandwidth tiers; the lower tier is stored conservatively.
/// Source: Apple Mac tech specs (apple.com/mac/compare). VERIFY before M3 estimates.
public enum ChipDatabase {
    public struct Entry: Sendable, Equatable {
        public let chipPrefix: String
        public let memoryBandwidthGBps: Double

        public init(chipPrefix: String, memoryBandwidthGBps: Double) {
            self.chipPrefix = chipPrefix
            self.memoryBandwidthGBps = memoryBandwidthGBps
        }
    }

    public static let entries: [Entry] = [
        Entry(chipPrefix: "apple m1", memoryBandwidthGBps: 68.25),
        Entry(chipPrefix: "apple m1 pro", memoryBandwidthGBps: 200),
        Entry(chipPrefix: "apple m1 max", memoryBandwidthGBps: 400),
        Entry(chipPrefix: "apple m1 ultra", memoryBandwidthGBps: 800),
        Entry(chipPrefix: "apple m2", memoryBandwidthGBps: 100),
        Entry(chipPrefix: "apple m2 pro", memoryBandwidthGBps: 200),
        Entry(chipPrefix: "apple m2 max", memoryBandwidthGBps: 400),
        Entry(chipPrefix: "apple m2 ultra", memoryBandwidthGBps: 800),
        Entry(chipPrefix: "apple m3", memoryBandwidthGBps: 100),
        Entry(chipPrefix: "apple m3 pro", memoryBandwidthGBps: 150),
        Entry(chipPrefix: "apple m3 max", memoryBandwidthGBps: 300),
        Entry(chipPrefix: "apple m4", memoryBandwidthGBps: 120),
        Entry(chipPrefix: "apple m4 pro", memoryBandwidthGBps: 273),
        Entry(chipPrefix: "apple m4 max", memoryBandwidthGBps: 410)
    ]

    public static func normalized(_ chipName: String) -> String {
        chipName
            .lowercased()
            .split(whereSeparator: { $0 == " " || $0 == "\t" || $0 == "\n" })
            .joined(separator: " ")
    }

    public static func memoryBandwidthGBps(forChipName chipName: String) -> Double? {
        let normalizedName = normalized(chipName)
        let matches = entries.filter { normalizedName.hasPrefix($0.chipPrefix) }
        return matches.max(by: { $0.chipPrefix.count < $1.chipPrefix.count })?.memoryBandwidthGBps
    }
}
