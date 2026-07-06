public enum HapticPattern: String, CaseIterable, Codable, Identifiable {
    case generic, alignment, levelChange

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .generic: return "Standard Tap"
        case .alignment: return "Soft Tap"
        case .levelChange: return "Double Tap"
        }
    }
}

public enum HapticIntensity {
    public static let range: ClosedRange<Int> = 1...10
    public static let `default`: Int = 3

    /// Seconds between repeated pulses within one intensity burst. Pulses fired closer together
    /// than this get coalesced by the Taptic Engine into what feels like a single tap, which is
    /// why intensity must space pulses out rather than fire them back-to-back with zero delay.
    public static let pulseInterval: Double = 0.06

    /// Clamps a raw intensity value into the supported 1...10 range.
    public static func clamp(_ value: Int) -> Int {
        min(range.upperBound, max(range.lowerBound, value))
    }
}
