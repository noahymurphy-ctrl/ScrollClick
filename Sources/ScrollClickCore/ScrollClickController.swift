import Foundation

public final class ScrollClickController {
    private var tracker: VelocityTracker
    private let hapticPerformer: HapticPerforming
    private let soundPlayer: SoundPlaying
    private let appState: AppState

    public init(
        tracker: VelocityTracker = VelocityTracker(),
        hapticPerformer: HapticPerforming,
        soundPlayer: SoundPlaying,
        appState: AppState
    ) {
        self.tracker = tracker
        self.hapticPerformer = hapticPerformer
        self.soundPlayer = soundPlayer
        self.appState = appState
    }

    /// Feed a raw scroll delta (points) at a timestamp (seconds).
    /// Fires one haptic pulse + one sound per detent crossing, only while enabled.
    public func handleScrollDelta(_ delta: Double, at timestamp: TimeInterval) {
        guard appState.enabled else { return }
        let crossings = tracker.addScrollDelta(delta, at: timestamp)
        guard crossings > 0 else { return }
        for _ in 0..<crossings {
            hapticPerformer.performHaptic(pattern: appState.hapticPattern, intensity: appState.hapticIntensity)
            soundPlayer.play(voice: appState.voice, volume: appState.volume)
        }
    }
}
