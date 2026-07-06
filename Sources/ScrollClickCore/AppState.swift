import Combine
import Foundation

public final class AppState: ObservableObject {
    private enum Keys {
        static let voice = "ScrollClick.voice"
        static let volume = "ScrollClick.volume"
        static let enabled = "ScrollClick.enabled"
        static let hapticPattern = "ScrollClick.hapticPattern"
        static let hapticIntensity = "ScrollClick.hapticIntensity"
    }

    private let defaults: UserDefaults

    @Published public var voice: Voice {
        didSet { defaults.set(voice.rawValue, forKey: Keys.voice) }
    }
    @Published public var volume: Float {
        didSet { defaults.set(volume, forKey: Keys.volume) }
    }
    @Published public var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Keys.enabled) }
    }
    @Published public var hapticPattern: HapticPattern {
        didSet { defaults.set(hapticPattern.rawValue, forKey: Keys.hapticPattern) }
    }
    @Published public var hapticIntensity: HapticIntensity {
        didSet { defaults.set(hapticIntensity.rawValue, forKey: Keys.hapticIntensity) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        if let rawVoice = defaults.string(forKey: Keys.voice), let storedVoice = Voice(rawValue: rawVoice) {
            voice = storedVoice
        } else {
            voice = .nok
        }

        if defaults.object(forKey: Keys.volume) != nil {
            volume = defaults.float(forKey: Keys.volume)
        } else {
            volume = 0.7
        }

        if defaults.object(forKey: Keys.enabled) != nil {
            enabled = defaults.bool(forKey: Keys.enabled)
        } else {
            enabled = true
        }

        if let rawPattern = defaults.string(forKey: Keys.hapticPattern), let storedPattern = HapticPattern(rawValue: rawPattern) {
            hapticPattern = storedPattern
        } else {
            hapticPattern = .generic
        }

        if defaults.object(forKey: Keys.hapticIntensity) != nil {
            let rawIntensity = defaults.integer(forKey: Keys.hapticIntensity)
            hapticIntensity = HapticIntensity(rawValue: rawIntensity) ?? .medium
        } else {
            hapticIntensity = .medium
        }
    }
}
