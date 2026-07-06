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
        XCTAssertTrue(state.enabled)
        XCTAssertEqual(state.hapticPattern, .generic)
        XCTAssertEqual(state.hapticIntensity, HapticIntensity.default)
    }

    func test_settingEnabled_persistsAcrossInstances() {
        let state = AppState(defaults: defaults)
        state.enabled = false
        let reloaded = AppState(defaults: defaults)
        XCTAssertFalse(reloaded.enabled)
    }

    func test_settingHapticPatternAndIntensity_persistsAcrossInstances() {
        let state = AppState(defaults: defaults)
        state.hapticPattern = .alignment
        state.hapticIntensity = 9
        let reloaded = AppState(defaults: defaults)
        XCTAssertEqual(reloaded.hapticPattern, .alignment)
        XCTAssertEqual(reloaded.hapticIntensity, 9)
    }

    func test_loadingOutOfRangeStoredIntensity_isClampedIntoRange() {
        defaults.set(999, forKey: "ScrollClick.hapticIntensity")
        let state = AppState(defaults: defaults)
        XCTAssertEqual(state.hapticIntensity, HapticIntensity.range.upperBound)
    }
}
