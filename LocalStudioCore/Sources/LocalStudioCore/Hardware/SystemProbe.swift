import Darwin
import Foundation

/// Thin, tolerant wrappers over sysctl and filesystem capacity. Anything unavailable
/// returns nil; callers must show an honest placeholder.
enum SystemProbe {
    static func string(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        return String(decoding: bytes, as: UTF8.self)
    }

    static func int(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return Int(value)
    }

    static func int64(_ name: String) -> Int64? {
        var value: Int64 = 0
        var size = MemoryLayout<Int64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0 else { return nil }
        return value
    }

    static func diskCapacity(fileManager: FileManager = .default) -> (free: UInt64, total: UInt64) {
        guard let attributes = try? fileManager.attributesOfFileSystem(forPath: NSHomeDirectory()) else {
            return (0, 0)
        }
        let free = (attributes[.systemFreeSize] as? NSNumber)?.uint64Value ?? 0
        let total = (attributes[.systemSize] as? NSNumber)?.uint64Value ?? 0
        return (free, total)
    }
}
