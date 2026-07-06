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

public enum HapticIntensity: Int, CaseIterable, Codable, Identifiable {
    case light = 1
    case medium = 2
    case strong = 3

    public var id: Int { rawValue }

    public var displayName: String {
        switch self {
        case .light: return "Light"
        case .medium: return "Medium"
        case .strong: return "Strong"
        }
    }

    /// Number of system haptic pulses fired back-to-back per detent crossing.
    /// The public haptic API has no intensity control, so a stronger feel is
    /// simulated by repeating the pulse rather than scaling its strength.
    public var pulseCount: Int { rawValue }
}
