import AppKit
import SwiftUI

/// App delegate for managing the menu bar and application lifecycle
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var eventMonitor: Any?

    @MainActor
    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMenuBar()
        setupServices()
        setupEventMonitor()
    }

    func applicationWillTerminate(_ notification: Notification) {
        cleanup()
    }

    // MARK: - Menu Bar Setup

    @MainActor
    private func setupMenuBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Voice to Text")
            button.action = #selector(togglePopover)
            button.target = self
        }

        popover = NSPopover()
        popover?.contentSize = NSSize(width: 300, height: 400)
        popover?.behavior = .transient
        popover?.contentViewController = NSHostingController(rootView: MenuBarView())
    }

    @MainActor
    private func setupServices() {
        let appState = AppState.shared

        // Initialize services
        appState.pasteService = PasteService()
        appState.audioRecorder = AudioRecorder()
        appState.transcriptionService = TranscriptionService()
        appState.commandManager = CommandManager()

        // Initialize gesture detector and fn key monitor
        let gestureDetector = GestureDetector(
            onHoldStart: { [weak appState] in
                Task { @MainActor in
                    appState?.startRecording(mode: .holdToRecord)
                }
            },
            onHoldEnd: { [weak appState] in
                Task { @MainActor in
                    appState?.stopRecording()
                }
            },
            onDoubleTap: { [weak appState] in
                Task { @MainActor in
                    guard let appState = appState else { return }
                    if appState.status == .ready {
                        appState.startRecording(mode: .toggleRecording)
                    }
                }
            },
            onSingleTap: { [weak appState] in
                Task { @MainActor in
                    appState?.stopRecording()
                }
            },
            isToggleRecording: { [weak appState] in
                guard let appState = appState else { return false }
                return appState.status == .recording && appState.recordingMode == .toggleRecording
            }
        )

        appState.fnKeyMonitor = FnKeyMonitor(gestureDetector: gestureDetector)
        appState.fnKeyMonitor?.startMonitoring()

        // Load transcription model
        Task {
            do {
                try await appState.transcriptionService?.loadModel(named: appState.selectedModel)
                await MainActor.run {
                    appState.isModelLoaded = true
                }
            } catch {
                print("Failed to load model: \(error)")
            }
        }

        // Update menu bar icon based on state
        setupStateObserver()
    }

    @MainActor
    private func setupStateObserver() {
        // Observe state changes to update menu bar icon
        Task {
            for await status in AppState.shared.$status.values {
                await MainActor.run {
                    updateMenuBarIcon(for: status)
                }
            }
        }
    }

    @MainActor
    private func updateMenuBarIcon(for status: AppStatus) {
        guard let button = statusItem?.button else { return }

        switch status {
        case .ready:
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Ready")
            button.contentTintColor = nil
        case .recording:
            button.image = NSImage(systemSymbolName: "mic.fill", accessibilityDescription: "Recording")
            button.contentTintColor = .systemRed
        case .transcribing:
            button.image = NSImage(systemSymbolName: "waveform", accessibilityDescription: "Transcribing")
            button.contentTintColor = .systemBlue
        case .error:
            button.image = NSImage(systemSymbolName: "exclamationmark.triangle.fill", accessibilityDescription: "Error")
            button.contentTintColor = .systemOrange
        }
    }

    private func setupEventMonitor() {
        // Close popover when clicking outside
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            if let popover = self?.popover, popover.isShown {
                popover.performClose(nil)
            }
        }
    }

    @objc private func togglePopover() {
        guard let button = statusItem?.button, let popover = popover else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)
        }
    }

    private func cleanup() {
        if let eventMonitor = eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
        Task { @MainActor in
            AppState.shared.fnKeyMonitor?.stopMonitoring()
        }
    }
}
