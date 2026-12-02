import XCTest
@testable import LocalStudioCore

final class HardwareFormattingTests: XCTestCase {
    func testMissingValuesAreDashes() {
        XCTAssertEqual(HardwareFormatting.bandwidth(nil), "—")
        XCTAssertEqual(HardwareFormatting.bytes(nil), "—")
        XCTAssertEqual(HardwareFormatting.measuredBytes(0), "—")
    }

    func testRealValuesAreNotDashes() {
        XCTAssertEqual(HardwareFormatting.bandwidth(400), "400 GB/s")
        XCTAssertNotEqual(HardwareFormatting.bytes(UInt64(48) * 1024 * 1024 * 1024), "—")
        XCTAssertNotEqual(HardwareFormatting.measuredBytes(1024), "—")
    }
}
