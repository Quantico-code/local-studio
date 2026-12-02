import XCTest
@testable import LocalStudioCore

final class HardwareSnapshotTests: XCTestCase {
    private func makeSnapshot() -> HardwareSnapshot {
        HardwareSnapshot(
            chipName: "Apple M2 Max",
            modelIdentifier: "Mac14,6",
            isAppleSilicon: true,
            cpuCores: 12,
            performanceCores: 8,
            efficiencyCores: 4,
            gpuCores: 38,
            totalMemoryBytes: UInt64(64) * 1024 * 1024 * 1024,
            memoryBandwidthGBps: 400,
            macOSVersion: "14.6.1",
            macOSMajorVersion: 14,
            freeDiskBytes: UInt64(500) * 1_000_000_000,
            totalDiskBytes: UInt64(1_000) * 1_000_000_000,
            metalRecommendedWorkingSetBytes: UInt64(48) * 1024 * 1024 * 1024,
            gpuWiredLimitBytes: nil,
            hasUnifiedMemory: true
        )
    }

    func testSummaryUsesRealValues() {
        let snapshot = makeSnapshot()
        XCTAssertEqual(snapshot.displaySummary, "Apple M2 Max · 64 GB")
    }

    func testDefaultWiredLimitIsNotReportedAsCustom() {
        let snapshot = makeSnapshot()
        XCTAssertFalse(snapshot.gpuWiredLimitIsCustom)
    }

    func testCustomWiredLimit() {
        var snapshot = makeSnapshot()
        snapshot.gpuWiredLimitBytes = UInt64(56) * 1024 * 1024 * 1024
        XCTAssertTrue(snapshot.gpuWiredLimitIsCustom)
    }

    func testSnapshotRoundTripsThroughCodable() throws {
        let snapshot = makeSnapshot()
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(HardwareSnapshot.self, from: data)
        XCTAssertEqual(decoded.chipName, snapshot.chipName)
        XCTAssertEqual(decoded.totalMemoryBytes, snapshot.totalMemoryBytes)
        XCTAssertEqual(
            decoded.scannedAt.timeIntervalSince1970,
            snapshot.scannedAt.timeIntervalSince1970,
            accuracy: 0.001
        )
    }
}
