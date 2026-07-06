import AppKit
import ScrollClickCore

public final class HapticEngine: HapticPerforming {
    public init() {}

    public func performHaptic(pattern: HapticPattern, intensity: Int) {
        let systemPattern = pattern.systemPattern
        let pulseCount = HapticIntensity.clamp(intensity)
        for _ in 0..<pulseCount {
            NSHapticFeedbackManager.defaultPerformer.perform(systemPattern, performanceTime: .now)
        }
    }
}

private extension HapticPattern {
    var systemPattern: NSHapticFeedbackManager.FeedbackPattern {
        switch self {
        case .generic: return .generic
        case .alignment: return .alignment
        case .levelChange: return .levelChange
        }
    }
}
