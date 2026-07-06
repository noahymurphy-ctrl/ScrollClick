import AppKit
import SwiftUI
import ScrollClickCore

public final class AppDelegate: NSObject, NSApplicationDelegate {
    private let appState = AppState()
    private let accessibilityChecker = AccessibilityChecker()
    private lazy var hapticEngine = HapticEngine()
    private lazy var controller = ScrollClickController(
        hapticPerformer: hapticEngine,
        appState: appState
    )
    private lazy var scrollMonitor = ScrollMonitor { [weak self] delta, timestamp in
        self?.controller.handleScrollDelta(delta, at: timestamp)
    }

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    public func applicationDidFinishLaunching(_ notification: Notification) {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let icon = NSImage(systemSymbolName: "computermouse", accessibilityDescription: "ScrollClick")
        icon?.isTemplate = true
        item.button?.image = icon
        item.button?.action = #selector(togglePopover)
        item.button?.target = self
        statusItem = item

        let popover = NSPopover()
        popover.behavior = .transient
        self.popover = popover

        scrollMonitor.start()
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button, let popover else { return }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.contentViewController = NSHostingController(
                rootView: MenuBarView(
                    appState: appState,
                    permissionState: PermissionEvaluator.evaluate(using: accessibilityChecker),
                    onRequestPermission: { [weak self] in self?.openAccessibilitySettings() },
                    onTestHaptic: { [weak self] in self?.testHaptic() }
                )
            )
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    private func testHaptic() {
        hapticEngine.performHaptic(pattern: appState.hapticPattern, intensity: appState.hapticIntensity)
    }
}
