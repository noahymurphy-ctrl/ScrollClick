public protocol HapticPerforming: AnyObject {
    /// `intensity` is a pulse count in `HapticIntensity.range` (1...10) — the public haptic
    /// API has no true strength control, so a stronger feel is simulated by repeating the pulse.
    func performHaptic(pattern: HapticPattern, intensity: Int)
}
