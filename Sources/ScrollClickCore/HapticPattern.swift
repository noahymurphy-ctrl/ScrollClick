public enum HapticPattern: String, CaseIterable, Codable, Identifiable {
    case generic, alignment, levelChange

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .generic: return "Generic"
        case .alignment: return "Alignment"
        case .levelChange: return "Level Change"
        }
    }
}

public enum HapticIntensity {
    public static let range: ClosedRange<Int> = 1...10
    public static let `default`: Int = 3

    /// Clamps a raw intensity value into the supported 1...10 range.
    public static func clamp(_ value: Int) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}
