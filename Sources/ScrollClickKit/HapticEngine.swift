import AppKit
import ScrollClickCore

public final class HapticEngine: HapticPerforming {
    public init() {}

    public func performHaptic() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }
}
