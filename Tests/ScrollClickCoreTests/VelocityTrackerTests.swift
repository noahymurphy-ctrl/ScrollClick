import XCTest
@testable import ScrollClickCore

final class VelocityTrackerTests: XCTestCase {
    func test_firstDelta_atExactlyOneDetent_triggersOneCrossing() {
        var tracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        let crossings = tracker.addScrollDelta(8.0, at: 0.0)
        XCTAssertEqual(crossings, 1)
    }

    func test_zeroDelta_triggersNoCrossing() {
        var tracker = VelocityTracker()
        let crossings = tracker.addScrollDelta(0.0, at: 0.0)
        XCTAssertEqual(crossings, 0)
    }

    func test_fastLargeDelta_producesFewerCrossingsPerDistanceThanSlowDelta() {
        // Slow: 8 points delivered as 8 separate 1-point deltas, one full second apart each
        // (velocity ~= 1/second each step keeps detentDistance near base).
        var slowTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        var slowCrossings = 0
        for i in 0..<8 {
            slowCrossings += slowTracker.addScrollDelta(1.0, at: Double(i))
        }

        // Fast: same total distance (8 points) delivered as one big delta in a tiny time window,
        // right after an initial event establishes a timestamp baseline.
        var fastTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = fastTracker.addScrollDelta(0.0001, at: 0.0)
        let fastCrossings = fastTracker.addScrollDelta(8.0, at: 0.001)

        XCTAssertGreaterThanOrEqual(slowCrossings, fastCrossings)
    }

    func test_reset_clearsAccumulatedDistanceAndVelocityHistory() {
        var tracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = tracker.addScrollDelta(5.0, at: 0.0) // accumulate 5, below the 8.0 threshold, no crossing yet
        tracker.reset()
        let crossings = tracker.addScrollDelta(5.0, at: 10.0) // should behave like a fresh start, not 5+5=10
        XCTAssertEqual(crossings, 0)
    }
}
