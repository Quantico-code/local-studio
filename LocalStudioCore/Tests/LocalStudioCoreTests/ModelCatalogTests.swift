import XCTest
@testable import LocalStudioCore

final class ModelCatalogTests: XCTestCase {
    private func qwenCatalog() throws -> ModelCatalog {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("LocalStudio/Resources/catalog.json")
        return try ModelCatalog.load(from: url)
    }

    func testBundledCatalogIsValidAndContainsQwen() throws {
        let catalog = try qwenCatalog()
        XCTAssertNoThrow(try catalog.validate())
        XCTAssertEqual(catalog.schemaVersion, 1)

        let qwen = try XCTUnwrap(catalog.model(id: "qwen3.8-flash-next"))
        XCTAssertEqual(qwen.capabilities.contextMax, 262_144)
        XCTAssertTrue(qwen.capabilities.tools)
        XCTAssertTrue(qwen.capabilities.vision)
        XCTAssertEqual(qwen.architecture.activeParameters, 6)
        XCTAssertEqual(qwen.architecture.ngramParameters, 51)
        XCTAssertEqual(qwen.architecture.mtpParameters, 4)
        XCTAssertEqual(qwen.architecture.layers, 48)
        XCTAssertEqual(qwen.architecture.kvHeads, 2)
        XCTAssertEqual(qwen.architecture.headDim, 256)
        XCTAssertEqual(qwen.architecture.experts, 512)
        XCTAssertEqual(qwen.architecture.activeExperts, 11)
    }

    func testQwenDefaultVariantIsTheMeasuredSushiPack() throws {
        let qwen = try XCTUnwrap(try qwenCatalog().model(id: "qwen3.8-flash-next"))
        let variant = try XCTUnwrap(qwen.defaultVariant)
        XCTAssertEqual(variant.id, "sushi-stq-2.75bpw")
        XCTAssertEqual(variant.format, "stq")
        XCTAssertEqual(variant.bitsPerWeight, 2.75)
        XCTAssertEqual(variant.measuredAtContext, 262_144)
        XCTAssertEqual(variant.residentBytes, 52_800_000_000)
        XCTAssertEqual(variant.ssdBytes, 32_000_000_000)
        XCTAssertEqual(variant.minEngineVersions["sushi"], "1.5.1")
        XCTAssertEqual(variant.minimumMacOS, "26.2")
        XCTAssertTrue(variant.notes?.contains("n-gram") ?? false)
    }

    func testQwenAtomicVariantKeepsTheKnownBoundaryHonest() throws {
        let qwen = try XCTUnwrap(try qwenCatalog().model(id: "qwen3.8-flash-next"))
        let variant = try XCTUnwrap(qwen.variants.first { $0.id == "atomic-ad-3.84bpw" })
        XCTAssertEqual(variant.measuredAtContext, 0)
        XCTAssertEqual(variant.residentBytes, 45_800_000_000)
        XCTAssertTrue(variant.notes?.contains("weights") ?? false)
        XCTAssertFalse(variant.notes?.contains("measured at 262") ?? true)
    }

    func testDuplicateModelIDsAreRejected() throws {
        let qwen = try XCTUnwrap(try qwenCatalog().model(id: "qwen3.8-flash-next"))
        let catalog = ModelCatalog(
            updatedAt: "2026-12-02",
            models: [qwen, qwen]
        )
        XCTAssertThrowsError(try catalog.validate()) { error in
            XCTAssertEqual(error as? CatalogValidationError, .duplicateModelID("qwen3.8-flash-next"))
        }
    }

    func testUnknownDefaultVariantIsRejected() throws {
        let qwen = try XCTUnwrap(try qwenCatalog().model(id: "qwen3.8-flash-next"))
        var broken = qwen
        broken.defaultVariantID = "missing"
        let catalog = ModelCatalog(updatedAt: "2026-12-02", models: [broken])
        XCTAssertThrowsError(try catalog.validate()) { error in
            XCTAssertEqual(
                error as? CatalogValidationError,
                .unknownDefaultVariant("qwen3.8-flash-next/missing")
            )
        }
    }
}
