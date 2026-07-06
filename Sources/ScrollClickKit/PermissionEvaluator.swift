public enum PermissionState: Equatable {
    case granted
    case needsPermission
}

public enum PermissionEvaluator {
    public static func evaluate(using checker: AccessibilityChecking) -> PermissionState {
        checker.isTrusted() ? .granted : .needsPermission
    }
}
