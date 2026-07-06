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
