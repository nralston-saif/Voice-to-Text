import SwiftUI

/// Visual indicator showing the current recording/transcription status
struct RecordingIndicator: View {
    @ObservedObject private var appState = AppState.shared
    @State private var isPulsing = false

    var body: some View {
        HStack(spacing: 12) {
            // Animated indicator
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.3))
                    .frame(width: 50, height: 50)
                    .scaleEffect(isPulsing ? 1.2 : 1.0)

                Circle()
                    .fill(statusColor)
                    .frame(width: 30, height: 30)

                statusIcon
                    .foregroundColor(.white)
                    .font(.system(size: 14, weight: .bold))
            }
            .animation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true), value: isPulsing)
            .onAppear {
                updatePulsingState()
            }
            .onChange(of: appState.status) { _, _ in
                updatePulsingState()
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(statusTitle)
                    .font(.headline)

                Text(statusDescription)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
        .background(statusColor.opacity(0.1))
        .cornerRadius(12)
    }

    private var statusColor: Color {
        switch appState.status {
        case .ready:
            return .green
        case .recording:
            return .red
        case .transcribing:
            return .blue
        case .error:
            return .orange
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch appState.status {
        case .ready:
            Image(systemName: "mic.fill")
        case .recording:
            Image(systemName: "waveform")
        case .transcribing:
            Image(systemName: "text.bubble.fill")
        case .error:
            Image(systemName: "exclamationmark.triangle.fill")
        }
    }

    private var statusTitle: String {
        switch appState.status {
        case .ready:
            return "Ready"
        case .recording:
            return "Recording..."
        case .transcribing:
            return "Transcribing..."
        case .error(let message):
            return "Error: \(message)"
        }
    }

    private var statusDescription: String {
        switch appState.status {
        case .ready:
            return "Press fn to start recording"
        case .recording:
            switch appState.recordingMode {
            case .holdToRecord:
                return "Release fn to transcribe"
            case .toggleRecording:
                return "Double-tap fn to stop"
            case .idle:
                return "Recording in progress"
            }
        case .transcribing:
            return "Processing your voice..."
        case .error:
            return "Try again"
        }
    }

    private func updatePulsingState() {
        isPulsing = appState.status == .recording
    }
}

