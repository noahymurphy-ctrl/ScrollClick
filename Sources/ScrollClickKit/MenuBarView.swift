import SwiftUI
import ScrollClickCore

public struct MenuBarView: View {
    @ObservedObject private var appState: AppState
    private let permissionState: PermissionState
    private let onRequestPermission: () -> Void
    private let onTestHaptic: () -> Void

    public init(
        appState: AppState,
        permissionState: PermissionState,
        onRequestPermission: @escaping () -> Void,
        onTestHaptic: @escaping () -> Void
    ) {
        self.appState = appState
        self.permissionState = permissionState
        self.onRequestPermission = onRequestPermission
        self.onTestHaptic = onTestHaptic
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if permissionState == .needsPermission {
                Button("Grant Accessibility Permission…", action: onRequestPermission)
                    .foregroundColor(.orange)
                Divider()
            }

            Toggle("Enabled", isOn: $appState.enabled)

            VStack(alignment: .leading, spacing: 4) {
                Picker("Haptic Pattern", selection: $appState.hapticPattern) {
                    ForEach(HapticPattern.allCases) { pattern in
                        Text(pattern.displayName).tag(pattern)
                    }
                }
                .pickerStyle(.menu)

                Text("Different built-in tap textures — use Test Haptic below to feel each one.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack {
                Text("Intensity: \(appState.hapticIntensity)")
                Slider(
                    value: Binding(
                        get: { Double(appState.hapticIntensity) },
                        set: { appState.hapticIntensity = Int($0.rounded()) }
                    ),
                    in: Double(HapticIntensity.range.lowerBound)...Double(HapticIntensity.range.upperBound),
                    step: 1
                )
            }

            Button("Test Haptic", action: onTestHaptic)
        }
        .padding()
        .frame(width: 260)
    }
}
