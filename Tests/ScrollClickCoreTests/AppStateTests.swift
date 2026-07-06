import XCTest
@testable import ScrollClickCore

final class AppStateTests: XCTestCase {
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: "com.scrollclick.tests")!
        defaults.removePersistentDomain(forName: "com.scrollclick.tests")
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: "com.scrollclick.tests")
        defaults = nil
        super.tearDown()
    }

    func test_defaults_whenNothingStored() {
        let state = AppState(defaults: defaults)
        XCTAssertEqual(state.voice, .nok)
        XCTAssertEqual(state.volume, 0.7)
        XCTAssertTrue(state.enabled)
        XCTAssertEqual(state.hapticPattern, .generic)
        XCTAssertEqual(state.hapticIntensity, .medium)
    }

    func test_settingHapticPatternAndIntensity_persistsAcrossInstances() {
        let state = AppState(defaults: defaults)
        state.hapticPattern = .alignment
        state.hapticIntensity = .strong
        let reloaded = AppState(defaults: defaults)
        XCTAssertEqual(reloaded.hapticPattern, .alignment)
        XCTAssertEqual(reloaded.hapticIntensity, .strong)
    }

    func test_settingVoice_persistsAcrossInstances() {
        let state = AppState(defaults: defaults)
        state.voice = .rub
        let reloaded = AppState(defaults: defaults)
        XCTAssertEqual(reloaded.voice, .rub)
    }

    func test_settingVolumeAndEnabled_persistsAcrossInstances() {
        let state = AppState(defaults: defaults)
        state.volume = 0.33
        state.enabled = false
        let reloaded = AppState(defaults: defaults)
        XCTAssertEqual(reloaded.volume, 0.33)
        XCTAssertFalse(reloaded.enabled)
    }
}
