# ScrollClick Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build ScrollClick, a macOS menu-bar app that fires synchronized trackpad haptic pulses and synthesized click sounds while the user scrolls, spaced according to scroll velocity.

**Architecture:** A Swift Package with three targets — `ScrollClickCore` (pure, hardware-free logic: velocity/detent math, voice synthesis, persisted app state, the haptic+sound sync controller, all behind protocols), `ScrollClickKit` (AppKit/AVFoundation integration: the real haptic engine, sound engine, global scroll monitor, accessibility permission check, SwiftUI menu bar UI), and `ScrollClick` (a thin executable that boots the app). This split keeps almost all business logic unit-testable without needing real trackpad hardware or an Accessibility grant in CI.

**Tech Stack:** Swift 5.9+, Swift Package Manager, SwiftUI + AppKit (`NSStatusItem`, `NSHapticFeedbackManager`, `NSEvent` global monitor), AVFoundation (`AVAudioEngine`), XCTest. Opened/built/run via Xcode (Xcode 26.6 confirmed installed) or `swift build` / `swift test` from the command line.

## Global Constraints

- Target macOS 14 (Sonoma) or later (per spec).
- No purchase/licensing flow, no Sparkle or any auto-update mechanism (per spec).
- Click sounds are procedurally synthesized in code — no bundled audio assets (per user decision during brainstorming).
- Full feature parity with Snick's on-screen feature set is in scope: 7 voices (Nok, Vyl, Glu, Dib, Plo, Tok, Rub), volume control, on/off toggle, velocity-aware detent spacing (per spec).
- App requires Accessibility permission to read global scroll events; must show a distinct "permission needed" state rather than silently doing nothing (per spec).
- Haptics must no-op gracefully (not crash) on Macs without a Force Touch trackpad; sound must still play (per spec).
- Project root: `/Users/noahmurphy/Developer/ScrollClick` (git repo already initialized, spec committed at `docs/superpowers/specs/2026-07-06-scrollclick-design.md`).
- `swift build` / `swift test` must be run from the package root (`/Users/noahmurphy/Developer/ScrollClick`) since Task 1's linker flags use a path relative to that root.

---

### Task 1: Package scaffold

**Files:**
- Create: `Package.swift`
- Create: `Sources/ScrollClickCore/.gitkeep` (placeholder, removed once Task 2 adds real files)
- Create: `Sources/ScrollClickKit/.gitkeep`
- Create: `Sources/ScrollClick/main.swift`
- Create: `Tests/ScrollClickCoreTests/.gitkeep`
- Create: `Tests/ScrollClickKitTests/.gitkeep`

**Interfaces:**
- Produces: a buildable Swift Package with targets `ScrollClickCore` (library), `ScrollClickKit` (library, depends on `ScrollClickCore`), `ScrollClick` (executable, depends on both), `ScrollClickCoreTests`, `ScrollClickKitTests`.

- [ ] **Step 1: Write `Package.swift`**

```swift
// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "ScrollClick",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ScrollClick", targets: ["ScrollClick"])
    ],
    targets: [
        .target(name: "ScrollClickCore"),
        .target(name: "ScrollClickKit", dependencies: ["ScrollClickCore"]),
        .executableTarget(
            name: "ScrollClick",
            dependencies: ["ScrollClickCore", "ScrollClickKit"]
        ),
        .testTarget(name: "ScrollClickCoreTests", dependencies: ["ScrollClickCore"]),
        .testTarget(name: "ScrollClickKitTests", dependencies: ["ScrollClickKit"])
    ]
)
```

- [ ] **Step 2: Create placeholder directories and a minimal executable entry point**

```bash
mkdir -p Sources/ScrollClickCore Sources/ScrollClickKit Sources/ScrollClick Tests/ScrollClickCoreTests Tests/ScrollClickKitTests
touch Sources/ScrollClickCore/.gitkeep Sources/ScrollClickKit/.gitkeep Tests/ScrollClickCoreTests/.gitkeep Tests/ScrollClickKitTests/.gitkeep
```

Write `Sources/ScrollClick/main.swift`:

```swift
print("ScrollClick scaffold OK")
```

- [ ] **Step 3: Build to verify the package resolves**

Run: `swift build`
Expected: `Build complete!` with no errors.

- [ ] **Step 4: Commit**

```bash
git add Package.swift Sources Tests
git commit -m "chore: scaffold ScrollClick Swift package"
```

---

### Task 2: VelocityTracker (detent-crossing math)

**Files:**
- Create: `Sources/ScrollClickCore/VelocityTracker.swift`
- Test: `Tests/ScrollClickCoreTests/VelocityTrackerTests.swift`

**Interfaces:**
- Produces: `public struct VelocityTracker` with `public init(baseDetentDistance: Double = 8.0, maxDetentDistance: Double = 32.0, velocityScale: Double = 40.0)`, `public mutating func addScrollDelta(_ delta: Double, at timestamp: TimeInterval) -> Int` (returns number of detent crossings triggered), `public mutating func reset()`.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import ScrollClickCore

final class VelocityTrackerTests: XCTestCase {
    func test_firstDelta_atExactlyOneDetent_triggersOneCrossing() {
        var tracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        let crossings = tracker.addScrollDelta(8.0, at: 0.0)
        XCTAssertEqual(crossings, 1)
    }

    func test_zeroDelta_triggersNoCrossing() {
        var tracker = VelocityTracker()
        let crossings = tracker.addScrollDelta(0.0, at: 0.0)
        XCTAssertEqual(crossings, 0)
    }

    func test_fastLargeDelta_producesFewerCrossingsPerDistanceThanSlowDelta() {
        // Slow: 8 points delivered as 8 separate 1-point deltas, one full second apart each
        // (velocity ~= 1/second each step keeps detentDistance near base).
        var slowTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        var slowCrossings = 0
        for i in 0..<8 {
            slowCrossings += slowTracker.addScrollDelta(1.0, at: Double(i))
        }

        // Fast: same total distance (8 points) delivered as one big delta in a tiny time window,
        // right after an initial event establishes a timestamp baseline.
        var fastTracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = fastTracker.addScrollDelta(0.0001, at: 0.0)
        let fastCrossings = fastTracker.addScrollDelta(8.0, at: 0.001)

        XCTAssertGreaterThanOrEqual(slowCrossings, fastCrossings)
    }

    func test_reset_clearsAccumulatedDistanceAndVelocityHistory() {
        var tracker = VelocityTracker(baseDetentDistance: 8.0, maxDetentDistance: 32.0, velocityScale: 40.0)
        _ = tracker.addScrollDelta(5.0, at: 0.0) // accumulate 5, below the 8.0 threshold, no crossing yet
        tracker.reset()
        let crossings = tracker.addScrollDelta(5.0, at: 10.0) // should behave like a fresh start, not 5+5=10
        XCTAssertEqual(crossings, 0)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter VelocityTrackerTests`
Expected: FAIL — `VelocityTracker` does not exist yet (compile error).

- [ ] **Step 3: Implement `VelocityTracker`**

```swift
import Foundation

public struct VelocityTracker {
    private let baseDetentDistance: Double
    private let maxDetentDistance: Double
    private let velocityScale: Double

    private var accumulatedDistance: Double = 0
    private var lastEventTime: TimeInterval?

    public init(baseDetentDistance: Double = 8.0, maxDetentDistance: Double = 32.0, velocityScale: Double = 40.0) {
        self.baseDetentDistance = baseDetentDistance
        self.maxDetentDistance = maxDetentDistance
        self.velocityScale = velocityScale
    }

    /// Feed a scroll delta (points) at a given timestamp (seconds).
    /// Returns the number of detent crossings triggered by this delta.
    public mutating func addScrollDelta(_ delta: Double, at timestamp: TimeInterval) -> Int {
        let absDelta = abs(delta)
        guard absDelta > 0 else { return 0 }

        let velocity: Double
        if let last = lastEventTime, timestamp > last {
            velocity = absDelta / (timestamp - last)
        } else {
            velocity = 0
        }
        lastEventTime = timestamp

        let detentDistance = min(maxDetentDistance, baseDetentDistance + velocity / velocityScale)

        accumulatedDistance += absDelta
        var crossings = 0
        while accumulatedDistance >= detentDistance {
            accumulatedDistance -= detentDistance
            crossings += 1
        }
        return crossings
    }

    public mutating func reset() {
        accumulatedDistance = 0
        lastEventTime = nil
    }
}
```

- [ ] **Step 4: Run tests to verify they pass**

Run: `swift test --filter VelocityTrackerTests`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add Sources/ScrollClickCore/VelocityTracker.swift Tests/ScrollClickCoreTests/VelocityTrackerTests.swift
git commit -m "feat: add velocity-aware detent tracker"
```

---

### Task 3: VoiceLibrary (synthesized click voices)

**Files:**
- Create: `Sources/ScrollClickCore/Voice.swift`
- Create: `Sources/ScrollClickCore/VoiceLibrary.swift`
- Test: `Tests/ScrollClickCoreTests/VoiceLibraryTests.swift`

**Interfaces:**
- Produces: `public enum Voice: String, CaseIterable, Codable, Identifiable` with cases `nok, vyl, glu, dib, plo, tok, rub` and `public var displayName: String`. `public enum VoiceLibrary` with `public static let sampleRate: Double` and `public static func makeBuffer(for voice: Voice) -> AVAudioPCMBuffer`.
- Consumes: nothing from earlier tasks.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
import AVFoundation
@testable import ScrollClickCore

final class VoiceLibraryTests: XCTestCase {
    func test_everyVoice_producesNonEmptyBuffer() {
        for voice in Voice.allCases {
            let buffer = VoiceLibrary.makeBuffer(for: voice)
            XCTAssertGreaterThan(buffer.frameLength, 0, "\(voice) produced an empty buffer")
        }
    }

    func test_differentVoices_produceAcousticallyDistinctBuffers() {
        let nokBuffer = VoiceLibrary.makeBuffer(for: .nok)
        let vylBuffer = VoiceLibrary.makeBuffer(for: .vyl)
        let nokSamples = nokBuffer.floatChannelData![0]
        let vylSamples = vylBuffer.floatChannelData![0]
        let compareCount = min(Int(nokBuffer.frameLength), Int(vylBuffer.frameLength))
        var identicalCount = 0
        for i in 0..<compareCount where nokSamples[i] == vylSamples[i] {
            identicalCount += 1
        }
        XCTAssertLessThan(identicalCount, compareCount, "nok and vyl buffers should not be sample-identical")
    }

    func test_buffer_decaysTowardSilence() {
        let buffer = VoiceLibrary.makeBuffer(for: .tok)
        let samples = buffer.floatChannelData![0]
        let count = Int(buffer.frameLength)
        let headCount = count / 10
        let tailCount = count / 10

        var headEnergy: Float = 0
        for i in 0..<headCount { headEnergy += abs(samples[i]) }
        headEnergy /= Float(headCount)

        var tailEnergy: Float = 0
        for i in (count - tailCount)..<count { tailEnergy += abs(samples[i]) }
        tailEnergy /= Float(tailCount)

        XCTAssertLessThan(tailEnergy, headEnergy, "buffer should decay toward the end, not sustain")
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter VoiceLibraryTests`
Expected: FAIL — `Voice` / `VoiceLibrary` do not exist yet.

- [ ] **Step 3: Implement `Voice`**

```swift
public enum Voice: String, CaseIterable, Codable, Identifiable {
    case nok, vyl, glu, dib, plo, tok, rub

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .nok: return "Nok"
        case .vyl: return "Vyl"
        case .glu: return "Glu"
        case .dib: return "Dib"
        case .plo: return "Plo"
        case .tok: return "Tok"
        case .rub: return "Rub"
        }
    }
}
```

- [ ] **Step 4: Implement `VoiceLibrary`**

```swift
import AVFoundation

struct VoiceParameters {
    let baseFrequency: Double
    let noiseMix: Double       // 0 = pure tone, 1 = pure noise
    let decaySeconds: Double
    let filterCutoff: Double   // Hz, one-pole lowpass applied to the noise component
}

public enum VoiceLibrary {
    public static let sampleRate: Double = 44_100

    private static let parameters: [Voice: VoiceParameters] = [
        .nok: VoiceParameters(baseFrequency: 900, noiseMix: 0.2, decaySeconds: 0.02, filterCutoff: 4000),
        .vyl: VoiceParameters(baseFrequency: 500, noiseMix: 0.5, decaySeconds: 0.04, filterCutoff: 2500),
        .glu: VoiceParameters(baseFrequency: 300, noiseMix: 0.6, decaySeconds: 0.06, filterCutoff: 1200),
        .dib: VoiceParameters(baseFrequency: 1200, noiseMix: 0.1, decaySeconds: 0.015, filterCutoff: 6000),
        .plo: VoiceParameters(baseFrequency: 220, noiseMix: 0.3, decaySeconds: 0.05, filterCutoff: 900),
        .tok: VoiceParameters(baseFrequency: 700, noiseMix: 0.15, decaySeconds: 0.03, filterCutoff: 3000),
        .rub: VoiceParameters(baseFrequency: 400, noiseMix: 0.7, decaySeconds: 0.045, filterCutoff: 1800),
    ]

    /// Synthesizes a short click: a tone/filtered-noise mix shaped by an exponential decay envelope.
    public static func makeBuffer(for voice: Voice) -> AVAudioPCMBuffer {
        let params = parameters[voice]!
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let frameCount = AVAudioFrameCount(params.decaySeconds * 4 * sampleRate)
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: max(frameCount, 1))!
        buffer.frameLength = buffer.frameCapacity

        var rngState: UInt64 = 0x9E3779B97F4A7C15 &+ UInt64(params.baseFrequency)
        func nextNoise() -> Double {
            rngState = rngState &* 6364136223846793005 &+ 1442695040888963407
            return (Double(rngState >> 11) / Double(1 << 53)) * 2 - 1
        }

        let channel = buffer.floatChannelData![0]
        let sampleCount = Int(buffer.frameLength)
        let dt = 1.0 / sampleRate
        var filteredNoise = 0.0
        let rc = 1.0 / (2 * Double.pi * params.filterCutoff)
        let alpha = dt / (rc + dt)

        for i in 0..<sampleCount {
            let t = Double(i) * dt
            let envelope = exp(-t / params.decaySeconds)
            let tone = sin(2 * Double.pi * params.baseFrequency * t)
            let rawNoise = nextNoise()
            filteredNoise += alpha * (rawNoise - filteredNoise)
            let sample = ((1 - params.noiseMix) * tone + params.noiseMix * filteredNoise) * envelope
            channel[i] = Float(sample)
        }
        return buffer
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `swift test --filter VoiceLibraryTests`
Expected: PASS (3 tests).

- [ ] **Step 6: Commit**

```bash
git add Sources/ScrollClickCore/Voice.swift Sources/ScrollClickCore/VoiceLibrary.swift Tests/ScrollClickCoreTests/VoiceLibraryTests.swift
git commit -m "feat: synthesize 7 procedural click voices"
```

---

### Task 4: AudioMath + AppState (volume clamping and persisted settings)

**Files:**
- Create: `Sources/ScrollClickCore/AudioMath.swift`
- Create: `Sources/ScrollClickCore/AppState.swift`
- Test: `Tests/ScrollClickCoreTests/AudioMathTests.swift`
- Test: `Tests/ScrollClickCoreTests/AppStateTests.swift`

**Interfaces:**
- Consumes: `Voice` (Task 3).
- Produces: `public enum AudioMath { public static func clampVolume(_ volume: Float) -> Float }`. `public final class AppState: ObservableObject` with `public init(defaults: UserDefaults = .standard)`, `@Published public var voice: Voice`, `@Published public var volume: Float`, `@Published public var enabled: Bool`.

- [ ] **Step 1: Write the failing tests**

```swift
// Tests/ScrollClickCoreTests/AudioMathTests.swift
import XCTest
@testable import ScrollClickCore

final class AudioMathTests: XCTestCase {
    func test_clampVolume_clampsBelowZeroToZero() {
        XCTAssertEqual(AudioMath.clampVolume(-0.5), 0.0)
    }

    func test_clampVolume_clampsAboveOneToOne() {
        XCTAssertEqual(AudioMath.clampVolume(1.5), 1.0)
    }

    func test_clampVolume_passesThroughMidRangeUnchanged() {
        XCTAssertEqual(AudioMath.clampVolume(0.42), 0.42)
    }
}
```

```swift
// Tests/ScrollClickCoreTests/AppStateTests.swift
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter AudioMathTests --filter AppStateTests`
Expected: FAIL — `AudioMath` / `AppState` do not exist yet.

- [ ] **Step 3: Implement `AudioMath`**

```swift
import Foundation

public enum AudioMath {
    public static func clampVolume(_ volume: Float) -> Float {
        min(1.0, max(0.0, volume))
    }
}
```

- [ ] **Step 4: Implement `AppState`**

```swift
import Combine
import Foundation

public final class AppState: ObservableObject {
    private enum Keys {
        static let voice = "ScrollClick.voice"
        static let volume = "ScrollClick.volume"
        static let enabled = "ScrollClick.enabled"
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
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `swift test --filter AudioMathTests --filter AppStateTests`
Expected: PASS (6 tests).

- [ ] **Step 6: Commit**

```bash
git add Sources/ScrollClickCore/AudioMath.swift Sources/ScrollClickCore/AppState.swift Tests/ScrollClickCoreTests/AudioMathTests.swift Tests/ScrollClickCoreTests/AppStateTests.swift
git commit -m "feat: add volume clamping and persisted app state"
```

---

### Task 5: ScrollClickController (haptic + sound sync logic, hardware-free)

**Files:**
- Create: `Sources/ScrollClickCore/HapticPerforming.swift`
- Create: `Sources/ScrollClickCore/SoundPlaying.swift`
- Create: `Sources/ScrollClickCore/ScrollClickController.swift`
- Test: `Tests/ScrollClickCoreTests/ScrollClickControllerTests.swift`

**Interfaces:**
- Consumes: `VelocityTracker` (Task 2), `Voice`/`VoiceLibrary` (Task 3), `AppState` (Task 4).
- Produces: `public protocol HapticPerforming: AnyObject { func performHaptic() }`. `public protocol SoundPlaying: AnyObject { func play(voice: Voice, volume: Float) }`. `public final class ScrollClickController` with `public init(tracker: VelocityTracker = VelocityTracker(), hapticPerformer: HapticPerforming, soundPlayer: SoundPlaying, appState: AppState)` and `public func handleScrollDelta(_ delta: Double, at timestamp: TimeInterval)`. Task 6/7's `HapticEngine`/`SoundEngine` will conform to these protocols.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import ScrollClickCore

private final class SpyHapticPerformer: HapticPerforming {
    private(set) var performCount = 0
    func performHaptic() { performCount += 1 }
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
        XCTAssertEqual(sound.playedVoices, [.nok])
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
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter ScrollClickControllerTests`
Expected: FAIL — `HapticPerforming` / `SoundPlaying` / `ScrollClickController` do not exist yet.

- [ ] **Step 3: Implement the protocols**

```swift
// Sources/ScrollClickCore/HapticPerforming.swift
public protocol HapticPerforming: AnyObject {
    func performHaptic()
}
```

```swift
// Sources/ScrollClickCore/SoundPlaying.swift
public protocol SoundPlaying: AnyObject {
    func play(voice: Voice, volume: Float)
}
```

- [ ] **Step 4: Implement `ScrollClickController`**

```swift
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
            hapticPerformer.performHaptic()
            soundPlayer.play(voice: appState.voice, volume: appState.volume)
        }
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `swift test --filter ScrollClickControllerTests`
Expected: PASS (3 tests).

- [ ] **Step 6: Commit**

```bash
git add Sources/ScrollClickCore/HapticPerforming.swift Sources/ScrollClickCore/SoundPlaying.swift Sources/ScrollClickCore/ScrollClickController.swift Tests/ScrollClickCoreTests/ScrollClickControllerTests.swift
git commit -m "feat: add hardware-free haptic+sound sync controller"
```

---

### Task 6: AccessibilityChecker + PermissionEvaluator

**Files:**
- Create: `Sources/ScrollClickKit/AccessibilityChecking.swift`
- Create: `Sources/ScrollClickKit/PermissionEvaluator.swift`
- Test: `Tests/ScrollClickKitTests/PermissionEvaluatorTests.swift`

**Interfaces:**
- Produces: `public protocol AccessibilityChecking { func isTrusted() -> Bool }`, `public struct AccessibilityChecker: AccessibilityChecking` (wraps `AXIsProcessTrusted()`), `public enum PermissionState: Equatable { case granted, needsPermission }`, `public enum PermissionEvaluator { public static func evaluate(using checker: AccessibilityChecking) -> PermissionState }`.

- [ ] **Step 1: Write the failing tests**

```swift
import XCTest
@testable import ScrollClickKit

private struct StubAccessibilityChecker: AccessibilityChecking {
    let trusted: Bool
    func isTrusted() -> Bool { trusted }
}

final class PermissionEvaluatorTests: XCTestCase {
    func test_trustedChecker_evaluatesToGranted() {
        let state = PermissionEvaluator.evaluate(using: StubAccessibilityChecker(trusted: true))
        XCTAssertEqual(state, .granted)
    }

    func test_untrustedChecker_evaluatesToNeedsPermission() {
        let state = PermissionEvaluator.evaluate(using: StubAccessibilityChecker(trusted: false))
        XCTAssertEqual(state, .needsPermission)
    }
}
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `swift test --filter PermissionEvaluatorTests`
Expected: FAIL — types do not exist yet.

- [ ] **Step 3: Implement `AccessibilityChecking`**

```swift
import ApplicationServices

public protocol AccessibilityChecking {
    func isTrusted() -> Bool
}

public struct AccessibilityChecker: AccessibilityChecking {
    public init() {}
    public func isTrusted() -> Bool {
        AXIsProcessTrusted()
    }
}
```

- [ ] **Step 4: Implement `PermissionEvaluator`**

```swift
public enum PermissionState: Equatable {
    case granted
    case needsPermission
}

public enum PermissionEvaluator {
    public static func evaluate(using checker: AccessibilityChecking) -> PermissionState {
        checker.isTrusted() ? .granted : .needsPermission
    }
}
```

- [ ] **Step 5: Run tests to verify they pass**

Run: `swift test --filter PermissionEvaluatorTests`
Expected: PASS (2 tests).

- [ ] **Step 6: Commit**

```bash
git add Sources/ScrollClickKit/AccessibilityChecking.swift Sources/ScrollClickKit/PermissionEvaluator.swift Tests/ScrollClickKitTests/PermissionEvaluatorTests.swift
git commit -m "feat: add accessibility permission evaluator"
```

---

### Task 7: HapticEngine, SoundEngine, ScrollMonitor (system integration)

**Files:**
- Create: `Sources/ScrollClickKit/HapticEngine.swift`
- Create: `Sources/ScrollClickKit/SoundEngine.swift`
- Create: `Sources/ScrollClickKit/ScrollMonitor.swift`
- Test: `Tests/ScrollClickKitTests/ScrollMonitorTests.swift`

**Interfaces:**
- Consumes: `HapticPerforming`, `SoundPlaying`, `Voice`, `VoiceLibrary`, `AudioMath` (from `ScrollClickCore`).
- Produces: `public final class HapticEngine: HapticPerforming`, `public final class SoundEngine: SoundPlaying`, `public final class ScrollMonitor` with `public init(onScroll: @escaping (Double, TimeInterval) -> Void)`, `public func start()`, `public func stop()`.

These are thin adapters over real hardware/OS APIs (haptic actuator, audio output, global event tap). Their internal logic was already covered by Core's tests (`AudioMath.clampVolume`, `VoiceLibrary.makeBuffer`, `ScrollClickController`'s crossing math); here we only smoke-test that `ScrollMonitor` can start/stop without crashing, since a real scroll-event/haptic/audio round-trip can only be confirmed manually with physical hardware (done in Task 9's manual verification step).

- [ ] **Step 1: Write the failing test**

```swift
import XCTest
@testable import ScrollClickKit

final class ScrollMonitorTests: XCTestCase {
    func test_startAndStop_doesNotCrashAndIsIdempotent() {
        var receivedCalls = 0
        let monitor = ScrollMonitor { _, _ in receivedCalls += 1 }

        monitor.start()
        monitor.start() // calling start twice must not install a second monitor or crash
        monitor.stop()
        monitor.stop() // calling stop twice must not crash

        XCTAssertEqual(receivedCalls, 0) // no synthetic scroll events were sent in this test
    }
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `swift test --filter ScrollMonitorTests`
Expected: FAIL — `ScrollMonitor` does not exist yet.

- [ ] **Step 3: Implement `HapticEngine`**

```swift
import AppKit
import ScrollClickCore

public final class HapticEngine: HapticPerforming {
    public init() {}

    public func performHaptic() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
    }
}
```

- [ ] **Step 4: Implement `SoundEngine`**

```swift
import AVFoundation
import ScrollClickCore

public final class SoundEngine: SoundPlaying {
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private var buffers: [Voice: AVAudioPCMBuffer] = [:]

    public init() {
        engine.attach(player)
        let format = AVAudioFormat(standardFormatWithSampleRate: VoiceLibrary.sampleRate, channels: 1)!
        engine.connect(player, to: engine.mainMixerNode, format: format)
        for voice in Voice.allCases {
            buffers[voice] = VoiceLibrary.makeBuffer(for: voice)
        }
        try? engine.start()
    }

    public func play(voice: Voice, volume: Float) {
        guard let buffer = buffers[voice] else { return }
        player.volume = AudioMath.clampVolume(volume)
        player.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !player.isPlaying {
            player.play()
        }
    }
}
```

- [ ] **Step 5: Implement `ScrollMonitor`**

```swift
import AppKit

public final class ScrollMonitor {
    private var monitor: Any?
    private let onScroll: (Double, TimeInterval) -> Void

    public init(onScroll: @escaping (Double, TimeInterval) -> Void) {
        self.onScroll = onScroll
    }

    public func start() {
        guard monitor == nil else { return }
        monitor = NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            self?.onScroll(Double(event.scrollingDeltaY), event.timestamp)
        }
    }

    public func stop() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
    }

    deinit {
        stop()
    }
}
```

- [ ] **Step 6: Run test to verify it passes**

Run: `swift test --filter ScrollMonitorTests`
Expected: PASS (1 test).

- [ ] **Step 7: Commit**

```bash
git add Sources/ScrollClickKit/HapticEngine.swift Sources/ScrollClickKit/SoundEngine.swift Sources/ScrollClickKit/ScrollMonitor.swift Tests/ScrollClickKitTests/ScrollMonitorTests.swift
git commit -m "feat: add haptic, sound, and scroll-monitor system adapters"
```

---

### Task 8: MenuBarView (SwiftUI)

**Files:**
- Create: `Sources/ScrollClickKit/MenuBarView.swift`

**Interfaces:**
- Consumes: `AppState`, `Voice` (`ScrollClickCore`), `PermissionState` (Task 6).
- Produces: `public struct MenuBarView: View` with `public init(appState: AppState, permissionState: PermissionState, onRequestPermission: @escaping () -> Void)`.

This is a SwiftUI view with no independent business logic (all logic lives in `AppState`/`PermissionEvaluator`, already tested); it is verified visually in Task 9's manual run rather than with a snapshot test, consistent with the spec's testing section.

- [ ] **Step 1: Implement `MenuBarView`**

```swift
import SwiftUI
import ScrollClickCore

public struct MenuBarView: View {
    @ObservedObject private var appState: AppState
    private let permissionState: PermissionState
    private let onRequestPermission: () -> Void

    public init(appState: AppState, permissionState: PermissionState, onRequestPermission: @escaping () -> Void) {
        self.appState = appState
        self.permissionState = permissionState
        self.onRequestPermission = onRequestPermission
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if permissionState == .needsPermission {
                Button("Grant Accessibility Permission…", action: onRequestPermission)
                    .foregroundColor(.orange)
                Divider()
            }

            Toggle("Enabled", isOn: $appState.enabled)

            Picker("Voice", selection: $appState.voice) {
                ForEach(Voice.allCases) { voice in
                    Text(voice.displayName).tag(voice)
                }
            }
            .pickerStyle(.menu)

            HStack {
                Text("Volume")
                Slider(value: $appState.volume, in: 0...1)
            }
        }
        .padding()
        .frame(width: 240)
    }
}
```

- [ ] **Step 2: Build to verify it compiles**

Run: `swift build`
Expected: `Build complete!` with no errors.

- [ ] **Step 3: Commit**

```bash
git add Sources/ScrollClickKit/MenuBarView.swift
git commit -m "feat: add menu bar SwiftUI view"
```

---

### Task 9: AppDelegate wiring, Info.plist, and manual verification

**Files:**
- Create: `Sources/ScrollClickKit/AppDelegate.swift`
- Create: `Sources/ScrollClick/Info.plist`
- Modify: `Sources/ScrollClick/main.swift`
- Modify: `Package.swift` (add linker flags embedding `Info.plist` into the executable)

**Interfaces:**
- Consumes: everything from Tasks 2–8.
- Produces: a runnable menu-bar app.

- [ ] **Step 1: Implement `AppDelegate`**

```swift
import AppKit
import SwiftUI
import ScrollClickCore

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appState = AppState()
    private let accessibilityChecker = AccessibilityChecker()
    private lazy var hapticEngine = HapticEngine()
    private lazy var soundEngine = SoundEngine()
    private lazy var controller = ScrollClickController(
        hapticPerformer: hapticEngine,
        soundPlayer: soundEngine,
        appState: appState
    )
    private lazy var scrollMonitor = ScrollMonitor { [weak self] delta, timestamp in
        self?.controller.handleScrollDelta(delta, at: timestamp)
    }

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.title = "🖱️"
        item.button?.action = #selector(togglePopover)
        item.button?.target = self
        statusItem = item

        let popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(
            rootView: MenuBarView(
                appState: appState,
                permissionState: PermissionEvaluator.evaluate(using: accessibilityChecker),
                onRequestPermission: { [weak self] in self?.openAccessibilitySettings() }
            )
        )
        self.popover = popover

        scrollMonitor.start()
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button, let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
```

- [ ] **Step 2: Write `Info.plist`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.noahmurphy.scrollclick</string>
    <key>CFBundleName</key>
    <string>ScrollClick</string>
    <key>CFBundleExecutable</key>
    <string>ScrollClick</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSUIElement</key>
    <true/>
</dict>
</plist>
```

- [ ] **Step 3: Update `main.swift`**

```swift
import AppKit
import ScrollClickKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
```

- [ ] **Step 4: Embed `Info.plist` via linker flags in `Package.swift`**

Update the `ScrollClick` executable target in `Package.swift`:

```swift
.executableTarget(
    name: "ScrollClick",
    dependencies: ["ScrollClickCore", "ScrollClickKit"],
    linkerSettings: [
        .unsafeFlags([
            "-Xlinker", "-sectcreate",
            "-Xlinker", "__TEXT",
            "-Xlinker", "__info_plist",
            "-Xlinker", "Sources/ScrollClick/Info.plist"
        ])
    ]
)
```

- [ ] **Step 5: Build**

Run: `swift build`
Expected: `Build complete!` with no errors. (Fix the `NSStatusItem(id:)` typo from Step 1 if the build reports it — use `NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)` as shown above.)

- [ ] **Step 6: Run the full test suite**

Run: `swift test`
Expected: All 19 tests from Tasks 2–7 pass with zero failures (4 VelocityTracker + 3 VoiceLibrary + 3 AudioMath + 3 AppState + 3 ScrollClickController + 2 PermissionEvaluator + 1 ScrollMonitor).

- [ ] **Step 7: Manual verification (use the `run` skill)**

Launch the built binary (`.build/debug/ScrollClick` or open the package in Xcode and Run), then:
1. Confirm a menu bar icon (🖱️) appears with no Dock icon.
2. Click it — confirm the popover shows the Enabled toggle, voice picker, and volume slider (and the "Grant Accessibility Permission…" button if permission hasn't been granted yet).
3. Grant Accessibility permission when prompted, restart the app.
4. Scroll on the trackpad — confirm you feel haptic pulses and hear clicks in sync, spaced tighter at slow scroll speed and more spread out when flinging.
5. Change the voice in the picker — confirm subsequent scrolls sound different.
6. Move the volume slider to 0 — confirm sound stops but haptics continue.
7. Toggle "Enabled" off — confirm both haptics and sound stop.

- [ ] **Step 8: Commit**

```bash
git add Sources/ScrollClickKit/AppDelegate.swift Sources/ScrollClick/Info.plist Sources/ScrollClick/main.swift Package.swift
git commit -m "feat: wire up menu bar app and Accessibility permission flow"
```
