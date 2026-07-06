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
        // Slow: 40 total points delivered as 20 x 2.0-point deltas, 1 second apart each.
        // Velocity stays low (~2 pts/sec) so detentDistance stays near base (~8.05), yielding 4 crossings.
        var slowTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        var slowCrossings = 0
        for i in 0..<20 {
            slowCrossings += slowTracker.addScrollDelta(2.0, at: Double(i))
        }

        // Fast: same total distance (40 points) delivered in one big delta immediately after
        // an initial event establishes a timestamp baseline. Velocity is huge, so detentDistance
        // saturates at maxDetentDistance (32.0), yielding only 1 crossing.
        var fastTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = fastTracker.addScrollDelta(0.0001, at: 0.0)
        let fastCrossings = fastTracker.addScrollDelta(40.0, at: 0.001)

        XCTAssertEqual(slowCrossings, 4)
        XCTAssertEqual(fastCrossings, 1)
        XCTAssertGreaterThan(slowCrossings, fastCrossings)
    }

    func test_reset_clearsAccumulatedDistanceAndVelocityHistory() {
        var tracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = tracker.addScrollDelta(5.0, at: 0.0) // accumulate 5, below the 8.0 threshold, no crossing yet
        tracker.reset()
        let crossings = tracker.addScrollDelta(5.0, at: 10.0) // should behave like a fresh start, not 5+5=10
        XCTAssertEqual(crossings, 0)
    }
}
