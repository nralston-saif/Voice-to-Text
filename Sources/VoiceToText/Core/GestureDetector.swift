import Foundation

/// Detects hold vs double-tap gestures from fn key events
final class GestureDetector {
    // MARK: - Configuration

    /// Time threshold for detecting a hold (vs tap)
    private let holdThreshold: TimeInterval = 0.3

    /// Maximum time between taps for double-tap detection
    private let doubleTapInterval: TimeInterval = 0.4

    // MARK: - Callbacks

    private let onHoldStart: () -> Void
    private let onHoldEnd: () -> Void
    private let onDoubleTap: () -> Void
    private let onSingleTap: () -> Void
    private let isToggleRecording: () -> Bool

    // MARK: - State

    private var keyDownTime: Date?
    private var lastTapTime: Date?
    private var isHolding = false
    private var holdTimer: Timer?
    private var tapCount = 0

    // MARK: - Initialization

    init(
        onHoldStart: @escaping () -> Void,
        onHoldEnd: @escaping () -> Void,
        onDoubleTap: @escaping () -> Void,
        onSingleTap: @escaping () -> Void = {},
        isToggleRecording: @escaping () -> Bool = { false }
    ) {
        self.onHoldStart = onHoldStart
        self.onHoldEnd = onHoldEnd
        self.onDoubleTap = onDoubleTap
        self.onSingleTap = onSingleTap
        self.isToggleRecording = isToggleRecording
    }

    // MARK: - Public Interface

    /// Called when fn key is pressed down
    func keyDown() {
        keyDownTime = Date()

        // Start a timer to detect hold
        holdTimer?.invalidate()
        holdTimer = Timer.scheduledTimer(withTimeInterval: holdThreshold, repeats: false) { [weak self] _ in
            self?.handleHoldDetected()
        }
    }

    /// Called when fn key is released
    func keyUp() {
        let now = Date()
        holdTimer?.invalidate()
        holdTimer = nil

        if isHolding {
            // End the hold
            isHolding = false
            onHoldEnd()
        } else if let downTime = keyDownTime {
            // This was a tap (quick press and release)
            let pressDuration = now.timeIntervalSince(downTime)

            if pressDuration < holdThreshold {
                handleTap(at: now)
            }
        }

        keyDownTime = nil
    }

    // MARK: - Private Methods

    private func handleHoldDetected() {
        guard !isHolding else { return }

        isHolding = true
        tapCount = 0  // Reset tap count when holding
        lastTapTime = nil
        onHoldStart()
    }

    private func handleTap(at time: Date) {
        // If we're in toggle recording mode, a single tap stops it
        if isToggleRecording() {
            tapCount = 0
            lastTapTime = nil
            onSingleTap()
            return
        }

        if let lastTap = lastTapTime, time.timeIntervalSince(lastTap) < doubleTapInterval {
            // Double tap detected
            tapCount = 0
            lastTapTime = nil
            onDoubleTap()
        } else {
            // First tap, wait to see if another tap comes
            tapCount = 1
            lastTapTime = time

            // Reset tap count after interval expires
            DispatchQueue.main.asyncAfter(deadline: .now() + doubleTapInterval) { [weak self] in
                guard let self = self else { return }
                if self.tapCount == 1 {
                    // Single tap expired without second tap
                    self.tapCount = 0
                    self.lastTapTime = nil
                }
            }
        }
    }
}
