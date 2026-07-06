import Foundation

public enum AudioMath {
    public static func clampVolume(_ volume: Float) -> Float {
        min(1.0, max(0.0, volume))
    }
}
