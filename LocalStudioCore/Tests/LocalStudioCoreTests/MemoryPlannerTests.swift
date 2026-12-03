import XCTest
@testable import LocalStudioCore

final class MemoryPlannerTests: XCTestCase {
    private func qwenVariant() throws -> ModelVariant {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("LocalStudio/Resources/catalog.json")
        let catalog = try ModelCatalog.load(from: url)
        let qwen = try XCTUnwrap(catalog.model(id: "qwen3.8-flash-next"))
        return try XCTUnwrap(qwen.defaultVariant)
    }

    private func hardware(
        memory: UInt64,
        wired: UInt64? = nil,
        metal: UInt64? = nil
    ) -> HardwareSnapshot {
        HardwareSnapshot(
            chipName: "Apple M2 Max",
            modelIdentifier: "Mac14,13",
            isAppleSilicon: true,
            cpuCores: 12,
            gpuCores: 38,
            totalMemoryBytes: memory,
            memoryBandwidthGBps: 400,
            macOSVersion: "26.2.0",
            macOSMajorVersion: 26,
            freeDiskBytes: 1_000_000_000_000,
            totalDiskBytes: 2_000_000_000_000,
            metalRecommendedWorkingSetBytes: metal,
            gpuWiredLimitBytes: wired,
            hasUnifiedMemory: true
        )
    }

    func testQwenAt64GBNeedsRaisedLimitButFitsWithHeadroom() throws {
        let gib = UInt64(1_073_741_824)
        let result = MemoryPlanner.plan(
            .init(
                variant: try qwenVariant(),
                hardware: hardware(memory: 64 * gib, metal: 48 * gib),
                contextTokens: 262_144
            )
        )

        XCTAssertEqual(result.status, .needsRaisedLimit)
        XCTAssertTrue(result.usesSSD)
        XCTAssertEqual(result.residentBytes, 52_800_000_000)
        XCTAssertGreaterThan(result.headroomBytes, 0)
        XCTAssertTrue(result.explanations.contains { $0.contains("raise") })
    }

    func testQwenAt56GBBudgetFitsUnderTheBudget() throws {
        let gib = UInt64(1_073_741_824)
        let result = MemoryPlanner.plan(
            .init(
                variant: try qwenVariant(),
                hardware: hardware(memory: 64 * gib, wired: 59_000 * 1_048_576),
                contextTokens: 262_144,
                memoryBudgetBytes: 56 * 1_000_000_000
            )
        )

        XCTAssertEqual(result.status, .runsFromSSD)
        XCTAssertEqual(result.residentBytes, 52_800_000_000)
        XCTAssertEqual(result.ssdBytes, 32_000_000_000)
        XCTAssertGreaterThan(result.headroomBytes, 0)
        XCTAssertEqual(result.headroomBytes, 3_200_000_000)
    }

    func testQwenAt16GBDoesNotFit() throws {
        let gib = UInt64(1_073_741_824)
        let result = MemoryPlanner.plan(
            .init(
                variant: try qwenVariant(),
                hardware: hardware(memory: 16 * gib),
                contextTokens: 262_144
            )
        )

        XCTAssertEqual(result.status, .wontFit)
        XCTAssertLessThan(result.headroomBytes, 0)
    }

    func testAtomicVariantAddsContextBeyondMeasuredWeights() throws {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("LocalStudio/Resources/catalog.json")
        let catalog = try ModelCatalog.load(from: url)
        let qwen = try XCTUnwrap(catalog.model(id: "qwen3.8-flash-next"))
        let variant = try XCTUnwrap(qwen.variants.first { $0.id == "atomic-ad-3.84bpw" })

        let gib = UInt64(1_073_741_824)
        let result = MemoryPlanner.plan(
            .init(
                variant: variant,
                hardware: hardware(memory: 64 * gib, metal: 48 * gib),
                contextTokens: 262_144
            )
        )

        XCTAssertEqual(result.residentBytes, 45_800_000_000 + (262_144 * 25_000))
        XCTAssertTrue(result.usesSSD)
    }

    func testContextIsCappedByVariantButStillReported() throws {
        let variant = try qwenVariant()
        let gib = UInt64(1_073_741_824)
        let result = MemoryPlanner.plan(
            .init(
                variant: variant,
                hardware: hardware(memory: 64 * gib, wired: 59_000 * 1_048_576),
                contextTokens: 300_000
            )
        )

        XCTAssertTrue(result.explanations.contains { $0.contains("exceeds") })
        XCTAssertGreaterThan(result.residentBytes, 52_800_000_000)
    }
}
