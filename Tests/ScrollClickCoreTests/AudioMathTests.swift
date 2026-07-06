import XCTest
@testable import ScrollClickCore

final class AudioMathTests: XCTestCase {
    func test_clampVolume_clampsBelowZeroToZero() {
        XCTAssertEqual(AudioMath.clampVolume(-0.5), 0.0)
    }

    func test_clampVolume_clampsAboveOneToOne() {
        XCTAssertEqual(AudioMath.clampVolume(1.5), 1.0)
    }

    func test_clampVolume_passesThroughMidRangeUnchanged() {
        XCTAssertEqual(AudioMath.clampVolume(0.42), 0.42)
    }
}
