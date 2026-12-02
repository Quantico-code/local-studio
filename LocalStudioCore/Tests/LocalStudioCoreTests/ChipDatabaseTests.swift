import XCTest
@testable import LocalStudioCore

final class ChipDatabaseTests: XCTestCase {
    func testKnownChips() {
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M2 Max"), 400)
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M2"), 100)
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M3 Pro"), 150)
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M4 Max"), 410)
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M1"), 68.25)
    }

    func testLongestPrefixWins() {
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M2 Ultra"), 800)
        XCTAssertEqual(ChipDatabase.memoryBandwidthGBps(forChipName: "apple   m2   max"), 400)
    }

    func testUnknownAndIntelChipsHaveNoGuess() {
        XCTAssertNil(ChipDatabase.memoryBandwidthGBps(forChipName: "Apple M5"))
        XCTAssertNil(ChipDatabase.memoryBandwidthGBps(forChipName: "Intel(R) Core(TM) i5-5250U CPU @ 1.60GHz"))
        XCTAssertNil(ChipDatabase.memoryBandwidthGBps(forChipName: ""))
    }
}
