public protocol HapticPerforming: AnyObject {
    func performHaptic(pattern: HapticPattern, intensity: HapticIntensity)
}
