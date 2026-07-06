import ApplicationServices

public protocol AccessibilityChecking {
    func isTrusted() -> Bool
}

public struct AccessibilityChecker: AccessibilityChecking {
    public init() {}
    public func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }
}
