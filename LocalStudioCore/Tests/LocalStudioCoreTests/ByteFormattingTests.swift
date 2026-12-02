import XCTest
@testable import LocalStudioCore

final class ByteFormattingTests: XCTestCase {
    func testSmallValues() {
        XCTAssertEqual(ByteFormatting.string(bytes: 0), "0 B")
        XCTAssertEqual(ByteFormatting.string(bytes: 512), "512 B")
        XCTAssertEqual(ByteFormatting.string(bytes: 1023), "1023 B")
    }

    func testScalesAndTrimsTrailingZero() {
        XCTAssertEqual(ByteFormatting.string(bytes: 1024), "1 KB")
        XCTAssertEqual(ByteFormatting.string(bytes: 1536), "1.5 KB")
        XCTAssertEqual(ByteFormatting.string(bytes: 1_048_576), "1 MB")
        XCTAssertEqual(ByteFormatting.string(bytes: 68_719_476_736), "64 GB")
        XCTAssertEqual(ByteFormatting.string(bytes: 1_099_511_627_776), "1 TB")
    }

    func testGigabyteHelper() {
        XCTAssertEqual(ByteFormatting.string(gigabytes: 22), "22 GB")
        XCTAssertEqual(ByteFormatting.string(gigabytes: 22.46), "22.5 GB")
    }
}
