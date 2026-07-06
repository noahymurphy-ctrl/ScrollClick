import Combine
import Foundation

public final class AppState: ObservableObject {
    private enum Keys {
        static let enabled = "ScrollClick.enabled"
        static let hapticPattern = "ScrollClick.hapticPattern"
        static let hapticIntensity = "ScrollClick.hapticIntensity"
    }

    private let defaults: UserDefaults

    @Published public var enabled: Bool {
        didSet { defaults.set(enabled, forKey: Keys.enabled) }
    }
    @Published public var hapticPattern: HapticPattern {
        didSet { defaults.set(hapticPattern.rawValue, forKey: Keys.hapticPattern) }
    }
    @Published public var hapticIntensity: Int {
        didSet { defaults.set(hapticIntensity, forKey: Keys.hapticIntensity) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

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
            hapticIntensity = HapticIntensity.clamp(defaults.integer(forKey: Keys.hapticIntensity))
        } else {
            hapticIntensity = HapticIntensity.default
        }
    }
}
