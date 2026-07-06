import XCTest
@testable import ScrollClickKit

final class ScrollMonitorTests: XCTestCase {
    func test_startAndStop_doesNotCrashAndIsIdempotent() {
        var receivedCalls = 0
        let monitor = ScrollMonitor { _, _ in receivedCalls += 1 }

        monitor.start()
        monitor.start() // calling start twice must not install a second monitor or crash
        monitor.stop()
        monitor.stop() // calling stop twice must not crash

        XCTAssertEqual(receivedCalls, 0) // no synthetic scroll events were sent in this test
    }
}
