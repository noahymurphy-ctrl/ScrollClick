import AppKit
import ScrollClickCore

public final class HapticEngine: HapticPerforming {
    public init() {}

    public func performHaptic(pattern: HapticPattern, intensity: Int) {
        let systemPattern = pattern.systemPattern
        let pulseCount = HapticIntensity.clamp(intensity)

        NSHapticFeedbackManager.defaultPerformer.perform(systemPattern, performanceTime: .now)
        guard pulseCount > 1 else { return }

        for i in 1..<pulseCount {
            let delay = Double(i) * HapticIntensity.pulseInterval
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                NSHapticFeedbackManager.defaultPerformer.perform(systemPattern, performanceTime: .now)
            }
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
