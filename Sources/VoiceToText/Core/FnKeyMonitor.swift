import AppKit
import Carbon.HIToolbox

/// Monitors fn key press/release events globally
final class FnKeyMonitor {
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var flagsMonitor: Any?
    private var isFnKeyDown = false
    private let gestureDetector: GestureDetector

    init(gestureDetector: GestureDetector) {
        self.gestureDetector = gestureDetector
    }

    deinit {
        stopMonitoring()
    }

    /// Start monitoring fn key events
    func startMonitoring() {
        // Monitor for flags changed events (modifier keys including fn)
        flagsMonitor = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
        }

        // Also monitor locally for when our app is focused
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
            self?.handleFlagsChanged(event)
            return event
        }
    }

    /// Stop monitoring fn key events
    func stopMonitoring() {
        if let monitor = flagsMonitor {
            NSEvent.removeMonitor(monitor)
            flagsMonitor = nil
        }
        if let monitor = localMonitor {
            NSEvent.removeMonitor(monitor)
            localMonitor = nil
        }
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
    }

    private func handleFlagsChanged(_ event: NSEvent) {
        // Check if fn key is currently pressed
        // The fn key is detected via NSEvent.ModifierFlags.function
        let fnPressed = event.modifierFlags.contains(.function)

        if fnPressed && !isFnKeyDown {
            // fn key just pressed
            isFnKeyDown = true
            gestureDetector.keyDown()
        } else if !fnPressed && isFnKeyDown {
            // fn key just released
            isFnKeyDown = false
            gestureDetector.keyUp()
        }
    }
}
