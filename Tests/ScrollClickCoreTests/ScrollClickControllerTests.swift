import XCTest
@testable import ScrollClickCore

private final class SpyHapticPerformer: HapticPerforming {
    private(set) var performCount = 0
    private(set) var lastPattern: HapticPattern?
    private(set) var lastIntensity: HapticIntensity?
    func performHaptic(pattern: HapticPattern, intensity: HapticIntensity) {
        performCount += 1
        lastPattern = pattern
        lastIntensity = intensity
    }
}

private final class SpySoundPlayer: SoundPlaying {
    private(set) var playedVoices: [Voice] = []
    func play(voice: Voice, volume: Float) { playedVoices.append(voice) }
}

final class ScrollClickControllerTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "com.scrollclick.controllertests")!
        defaults.removePersistentDomain(forName: "com.scrollclick.controllertests")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: "com.scrollclick.controllertests")
        defaults = nil
        super.tearDown()
    }

    func test_enabledState_firesOneHapticAndOneSoundPerCrossing() {
        let haptic = SpyHapticPerformer()
        let sound = SpySoundPlayer()
        let appState = AppState(defaults: defaults) // enabled = true by default, voice = .nok
        let controller = ScrollClickController(
            tracker: VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0),
            hapticPerformer: haptic,
            soundPlayer: sound,
            appState: appState
        )

        controller.handleScrollDelta(8.0, at: 0.0) // exactly one detent, per VelocityTracker's known behavior

        XCTAssertEqual(haptic.performCount, 1)
        XCTAssertEqual(haptic.lastPattern, .generic) // AppState default
        XCTAssertEqual(haptic.lastIntensity, .medium) // AppState default
        XCTAssertEqual(sound.playedVoices, [.nok])
    }

    func test_customHapticPatternAndIntensity_arePassedToPerformer() {
        let haptic = SpyHapticPerformer()
        let sound = SpySoundPlayer()
        let appState = AppState(defaults: defaults)
        appState.hapticPattern = .levelChange
        appState.hapticIntensity = .strong
        let controller = ScrollClickController(
            tracker: VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0),
            hapticPerformer: haptic,
            soundPlayer: sound,
            appState: appState
        )

        controller.handleScrollDelta(8.0, at: 0.0)

        XCTAssertEqual(haptic.lastPattern, .levelChange)
        XCTAssertEqual(haptic.lastIntensity, .strong)
    }

    func test_disabledState_firesNothing() {
        let haptic = SpyHapticPerformer()
        let sound = SpySoundPlayer()
        let appState = AppState(defaults: defaults)
        appState.enabled = false
        let controller = ScrollClickController(
            tracker: VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0),
            hapticPerformer: haptic,
            soundPlayer: sound,
            appState: appState
        )

        controller.handleScrollDelta(8.0, at: 0.0)

        XCTAssertEqual(haptic.performCount, 0)
        XCTAssertTrue(sound.playedVoices.isEmpty)
    }

    func test_multipleCrossingsInOneDelta_firesOncePerCrossing() {
        let haptic = SpyHapticPerformer()
        let sound = SpySoundPlayer()
        let appState = AppState(defaults: defaults)
        let controller = ScrollClickController(
            tracker: VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0),
            hapticPerformer: haptic,
            soundPlayer: sound,
            appState: appState
        )

        // First call establishes a timestamp baseline (velocity 0, detentDistance = base = 8.0).
        controller.handleScrollDelta(0.0001, at: 0.0)
        // 100 points arriving 0.001s later is a very high velocity, so detentDistance saturates at
        // maxDetentDistance (32.0): accumulated ~= 100.0001, 100.0001 / 32.0 = 3 crossings, remainder ~4.
        controller.handleScrollDelta(100.0, at: 0.001)

        XCTAssertEqual(haptic.performCount, 3)
        XCTAssertEqual(sound.playedVoices.count, 3)
    }
}
