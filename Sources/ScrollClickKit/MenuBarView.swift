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

            Divider()

            Picker("Haptic Pattern", selection: $appState.hapticPattern) {
                ForEach(HapticPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .pickerStyle(.menu)

            Picker("Haptic Intensity", selection: $appState.hapticIntensity) {
                ForEach(HapticIntensity.allCases) { intensity in
                    Text(intensity.displayName).tag(intensity)
                }
            }
            .pickerStyle(.menu)
        }
        .padding()
        .frame(width: 240)
    }
}
