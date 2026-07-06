import XCTest
@testable import ScrollClickKit

private struct StubAccessibilityChecker: AccessibilityChecking {
    let trusted: Bool
    func isTrusted() -> Bool { trusted }
}

final class PermissionEvaluatorTests: XCTestCase {
    func test_trustedChecker_evaluatesToGranted() {
        let state = PermissionEvaluator.evaluate(using: StubAccessibilityChecker(trusted: true))
        XCTAssertEqual(state, .granted)
    }

    func test_untrustedChecker_evaluatesToNeedsPermission() {
        let state = PermissionEvaluator.evaluate(using: StubAccessibilityChecker(trusted: false))
        XCTAssertEqual(state, .needsPermission)
    }
}
