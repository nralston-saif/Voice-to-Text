import AppKit
import Carbon.HIToolbox

/// Service for pasting text into the focused application
final class PasteService {
    private var previousClipboardContents: String?
    private var shouldRestoreClipboard = true

    init() {}

    /// Paste text into the currently focused text field
    func paste(text: String) async throws {
        // Save current clipboard contents
        let pasteboard = NSPasteboard.general
        previousClipboardContents = pasteboard.string(forType: .string)

        // Write new text to clipboard
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        // Small delay to ensure clipboard is updated
        try await Task.sleep(nanoseconds: 50_000_000) // 50ms

        // Simulate Cmd+V
        simulatePaste()

        // Optionally restore previous clipboard contents after a delay
        if shouldRestoreClipboard, let previous = previousClipboardContents {
            Task {
                try await Task.sleep(nanoseconds: 500_000_000) // 500ms
                await MainActor.run {
                    let currentPasteboard = NSPasteboard.general
                    // Only restore if clipboard still contains our text
                    if currentPasteboard.string(forType: .string) == text {
                        currentPasteboard.clearContents()
                        currentPasteboard.setString(previous, forType: .string)
                    }
                }
            }
        }
    }

    /// Simulate Cmd+V keystroke
    private func simulatePaste() {
        let source = CGEventSource(stateID: .combinedSessionState)

        // Key code for 'V' is 9
        let vKeyCode: CGKeyCode = 9

        // Create key down event with Command modifier
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: true) else {
            return
        }
        keyDown.flags = .maskCommand

        // Create key up event
        guard let keyUp = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: false) else {
            return
        }
        keyUp.flags = .maskCommand

        // Post the events
        keyDown.post(tap: .cghidEventTap)
        keyUp.post(tap: .cghidEventTap)
    }

    /// Check if accessibility permissions are granted
    static func checkAccessibilityPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// Request accessibility permissions (opens System Preferences)
    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}
