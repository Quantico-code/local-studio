import Foundation

public struct HardwareSnapshot: Sendable, Equatable, Codable {
    public var chipName: String
    public var modelIdentifier: String
    public var isAppleSilicon: Bool
    public var cpuCores: Int
    public var performanceCores: Int?
    public var efficiencyCores: Int?
    public var gpuCores: Int?
    public var totalMemoryBytes: UInt64
    public var memoryBandwidthGBps: Double?
    public var macOSVersion: String
    public var macOSMajorVersion: Int
    public var freeDiskBytes: UInt64
    public var totalDiskBytes: UInt64
    public var metalRecommendedWorkingSetBytes: UInt64?
    public var gpuWiredLimitBytes: UInt64?
    public var hasUnifiedMemory: Bool
    public var scannedAt: Date

    public init(
        chipName: String,
        modelIdentifier: String,
        isAppleSilicon: Bool,
        cpuCores: Int,
        performanceCores: Int? = nil,
        efficiencyCores: Int? = nil,
        gpuCores: Int? = nil,
        totalMemoryBytes: UInt64,
        memoryBandwidthGBps: Double? = nil,
        macOSVersion: String,
        macOSMajorVersion: Int,
        freeDiskBytes: UInt64,
        totalDiskBytes: UInt64,
        metalRecommendedWorkingSetBytes: UInt64? = nil,
        gpuWiredLimitBytes: UInt64? = nil,
        hasUnifiedMemory: Bool,
        scannedAt: Date = Date()
    ) {
        self.chipName = chipName
        self.modelIdentifier = modelIdentifier
        self.isAppleSilicon = isAppleSilicon
        self.cpuCores = cpuCores
        self.performanceCores = performanceCores
        self.efficiencyCores = efficiencyCores
        self.gpuCores = gpuCores
        self.totalMemoryBytes = totalMemoryBytes
        self.memoryBandwidthGBps = memoryBandwidthGBps
        self.macOSVersion = macOSVersion
        self.macOSMajorVersion = macOSMajorVersion
        self.freeDiskBytes = freeDiskBytes
        self.totalDiskBytes = totalDiskBytes
        self.metalRecommendedWorkingSetBytes = metalRecommendedWorkingSetBytes
        self.gpuWiredLimitBytes = gpuWiredLimitBytes
        self.hasUnifiedMemory = hasUnifiedMemory
        self.scannedAt = scannedAt
    }

    /// "Apple M2 Max · 64 GB", used in onboarding and the Inspector.
    public var displaySummary: String {
        "\(chipName) · \(ByteFormatting.string(bytes: totalMemoryBytes))"
    }

    /// True only when a non-default wired limit has been applied.
    public var gpuWiredLimitIsCustom: Bool {
        (gpuWiredLimitBytes ?? 0) > 0
    }
}
