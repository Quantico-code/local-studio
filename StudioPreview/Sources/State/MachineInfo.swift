import Darwin
import Foundation

/// What this Mac actually reports. The preview shell shows measured values where
/// it can read them, and an em dash where it cannot, rather than inventing specs.
enum MachineInfo {
    static let model = sysctlString("hw.model") ?? "Mac"
    static let chip = sysctlString("machdep.cpu.brand_string") ?? "Unknown processor"
    static let cores = ProcessInfo.processInfo.processorCount
    static let memoryBytes = ProcessInfo.processInfo.physicalMemory
    static let os = ProcessInfo.processInfo.operatingSystemVersionString
        .replacingOccurrences(of: "Version ", with: "")
    static let user = NSUserName()
    static let isAppleSilicon = chip.contains("Apple")

    /// The app's own physical footprint, the same number Activity Monitor calls
    /// "Memory". Returns 0 when the kernel declines.
    static var footprintBytes: UInt64 {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size
        )
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), rebound, &count)
            }
        }
        return result == KERN_SUCCESS ? info.phys_footprint : 0
    }

    static func bytes(_ value: UInt64) -> String {
        guard value > 0 else { return "—" }
        let formatter = ByteCountFormatter()
        formatter.countStyle = .memory
        formatter.allowedUnits = [.useGB, .useMB, .useKB]
        formatter.includesUnit = true
        return formatter.string(fromByteCount: Int64(value))
    }

    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }
}
