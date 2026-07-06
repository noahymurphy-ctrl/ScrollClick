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

            Picker("Haptic Pattern", selection: $appState.hapticPattern) {
                ForEach(HapticPattern.allCases) { pattern in
                    Text(pattern.displayName).tag(pattern)
                }
            }
            .pickerStyle(.menu)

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
        }
        .padding()
        .frame(width: 240)
    }
}
