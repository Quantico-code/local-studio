import Foundation
import IOKit
import Metal

/// Metal working-set size and GPU core count. The core-count property is not present
/// on every Mac; nil becomes "—" in the UI.
enum GPUProbe {
    struct Info {
        var recommendedWorkingSetBytes: UInt64?
        var hasUnifiedMemory: Bool
        var coreCount: Int?
    }

    static func info() -> Info {
        let coreCount = ioCoreCount()
        guard let device = MTLCreateSystemDefaultDevice() else {
            return Info(recommendedWorkingSetBytes: nil, hasUnifiedMemory: false, coreCount: coreCount)
        }
        return Info(
            recommendedWorkingSetBytes: device.recommendedMaxWorkingSetSize,
            hasUnifiedMemory: device.hasUnifiedMemory,
            coreCount: coreCount
        )
    }

    private static func ioCoreCount() -> Int? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { _ = IOObjectRelease(iterator) }

        var service = IOIteratorNext(iterator)
        while service != 0 {
            if let number = IORegistryEntryCreateCFProperty(
                service,
                "gpu-core-count" as CFString,
                kCFAllocatorDefault,
                0
            )?.takeRetainedValue() as? NSNumber, number.intValue > 0 {
                _ = IOObjectRelease(service)
                return number.intValue
            }
            _ = IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
        return nil
    }
}
