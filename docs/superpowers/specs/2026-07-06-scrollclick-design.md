# ScrollClick — Design Spec

## Summary

ScrollClick is a macOS menu-bar app that adds synchronized trackpad haptic pulses and click sounds to scrolling, replicating the core experience of the app "Snick." It is a personal clone: no licensing/purchase flow, no auto-updater. Full feature parity with Snick's on-screen feature set (7 voices, volume, toggle, velocity-aware spacing) is in scope; sounds are procedurally synthesized rather than copied from Snick's actual audio assets.

## Goals

- Detect trackpad scroll events system-wide (works while any app is focused).
- On each "detent" crossing (a unit of scroll distance), fire a haptic pulse on the trackpad and play a short click sound in sync.
- Space detents based on scroll velocity: tight/frequent at slow scroll speeds, wider/blurred at high speed — matching the feel of a mechanical scroll wheel.
- Offer 7 distinct synthesized click voices, a volume control, and an on/off toggle, all from a menu-bar interface.
- Persist user's chosen voice/volume/enabled state across launches.

## Non-goals

- No purchase/licensing flow.
- No Sparkle or any auto-update mechanism.
- No onboarding flow beyond a one-time Accessibility-permission prompt.
- No support for non-Force-Touch trackpads' haptics (sound-only fallback is acceptable there).

## Architecture

| Component | Responsibility |
|---|---|
| `ScrollClickApp.swift` | App entry point. Menu-bar-only app (`LSUIElement` in Info.plist), `NSStatusItem` for the menu bar icon, no Dock icon or main window. |
| `ScrollMonitor` | Uses `NSEvent.addGlobalMonitorForEvents(matching: .scrollWheel)` to observe scroll deltas system-wide. Requires Accessibility permission (`AXIsProcessTrusted`). |
| `VelocityTracker` | Accumulates scroll delta over time and determines when a detent threshold is crossed. Implements the velocity-aware spacing: as scroll speed increases, the distance-per-detent increases (fewer, more spread out clicks when flinging; tight clicks at slow scroll). |
| `HapticEngine` | Wraps `NSHapticFeedbackManager.defaultPerformer.perform(_:performanceTime:)`. Called once per detent crossing. No-ops safely if no Force Touch trackpad is present (the API already handles this; on other Macs it's non-fatal). |
| `SoundEngine` | Plays a short synthesized click via `AVAudioEngine` + `AVAudioPlayerNode`. Pre-renders one audio buffer per voice at app launch (not per-click) to keep latency low. Applies the current volume setting. |
| `VoiceLibrary` | Defines 7 procedurally synthesized voices (named after Snick's: Nok, Vyl, Glu, Dib, Plo, Tok, Rub), each as a small set of synthesis parameters: base frequency, noise-vs-tone mix, decay envelope shape/length, and a resonant filter cutoff. Renders each to a `PCM` buffer once. |
| `MenuBarView` | SwiftUI view hosted in the status item's menu/popover: on/off toggle, voice picker (7 options), volume slider. |
| `AppState` | Holds current voice selection, volume, enabled state. Persisted via `UserDefaults`. Single source of truth, observed by `MenuBarView`. |

## Data Flow

1. `ScrollMonitor` receives a `.scrollWheel` `NSEvent` and extracts the scroll delta.
2. `VelocityTracker` accumulates the delta, computes current scroll velocity, and checks whether a detent boundary has been crossed (boundary spacing widens with velocity).
3. On each crossing, in the same tick:
   - `HapticEngine.perform()` fires the haptic pulse.
   - `SoundEngine.play(voice: AppState.currentVoice, volume: AppState.volume)` plays the pre-rendered buffer for the current voice.
4. If `AppState.enabled == false`, `ScrollMonitor`'s callback short-circuits before step 2 (no haptic, no sound).

## Permissions

- The app requires Accessibility permission to receive global scroll events via `NSEvent.addGlobalMonitorForEvents`.
- On first launch, if `AXIsProcessTrusted()` returns false, the menu bar shows a "Grant Accessibility Permission" item that deep-links to System Settings → Privacy & Security → Accessibility, instead of silently failing to detect scrolls.
- The app reads no content and transmits nothing off the Mac (matches Snick's stated data-handling claim).

## Error Handling

- No Accessibility permission → menu bar shows a distinct "permission needed" state; no crash, no silent no-op.
- No Force Touch trackpad → haptic calls are skipped gracefully (verified as a no-op on non-Force-Touch hardware); sound still plays.
- Audio engine failure to start → log and disable sound playback for the session rather than crashing; haptics continue to function independently.

## Testing

- Unit tests for `VelocityTracker`'s detent-crossing math: given a sequence of scroll deltas over time, assert the expected number and timing of detent crossings at various velocities. Pure logic, no hardware dependency.
- Unit tests for `VoiceLibrary` buffer generation: assert each voice produces a non-empty, correctly-shaped PCM buffer and that the 7 voices are acoustically distinct (e.g. differing spectral centroid or envelope length), without needing to "listen" to them.
- Manual verification via the `run` skill: launch the app, scroll the trackpad, confirm haptic pulses and audio fire in sync and respond to voice/volume changes from the menu bar.
