import Foundation

/// Composes a hardware snapshot from real system probes. Nothing is hard-coded to
/// the development machine: every field is read, and unknown values stay nil.
public enum HardwareScanner {
    public static func scan(fileManager: FileManager = .default) -> HardwareSnapshot {
        let chipName = SystemProbe.string("machdep.cpu.brand_string") ?? "Unknown"
        #if arch(arm64)
        let compiledForAppleSilicon = true
        #else
        let compiledForAppleSilicon = false
        #endif
        let reportsArm64 = SystemProbe.int("hw.optional.arm64") == 1
        let isAppleSilicon = compiledForAppleSilicon
            || reportsArm64
            || chipName.localizedCaseInsensitiveContains("Apple")

        let operatingSystem = ProcessInfo.processInfo.operatingSystemVersion
        let disk = SystemProbe.diskCapacity(fileManager: fileManager)
        let gpu = GPUProbe.info()

        let wiredLimitMB = SystemProbe.int64("iogpu.wired_limit_mb")
        let wiredLimitBytes: UInt64?
        if let wiredLimitMB, wiredLimitMB > 0 {
            wiredLimitBytes = UInt64(wiredLimitMB) * 1_048_576
        } else {
            wiredLimitBytes = nil
        }

        return HardwareSnapshot(
            chipName: chipName,
            modelIdentifier: SystemProbe.string("hw.model") ?? "Unknown",
            isAppleSilicon: isAppleSilicon,
            cpuCores: ProcessInfo.processInfo.processorCount,
            performanceCores: SystemProbe.int("hw.perflevel0.physicalcpu"),
            efficiencyCores: SystemProbe.int("hw.perflevel1.physicalcpu"),
            gpuCores: gpu.coreCount,
            totalMemoryBytes: ProcessInfo.processInfo.physicalMemory,
            memoryBandwidthGBps: ChipDatabase.memoryBandwidthGBps(forChipName: chipName),
            macOSVersion: "\(operatingSystem.majorVersion).\(operatingSystem.minorVersion).\(operatingSystem.patchVersion)",
            macOSMajorVersion: operatingSystem.majorVersion,
            freeDiskBytes: disk.free,
            totalDiskBytes: disk.total,
            metalRecommendedWorkingSetBytes: gpu.recommendedWorkingSetBytes,
            gpuWiredLimitBytes: wiredLimitBytes,
            hasUnifiedMemory: gpu.hasUnifiedMemory
        )
    }
}

public actor HardwareProfiler {
    public init() {}

    public func scan() -> HardwareSnapshot {
        HardwareScanner.scan()
    }
}
