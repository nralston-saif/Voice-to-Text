import Foundation
import SwiftUI
import Combine

/// Recording modes for the app
enum RecordingMode: Equatable {
    case idle
    case holdToRecord      // Recording while fn is held
    case toggleRecording   // Recording via double-tap toggle
}

/// App status for UI display
enum AppStatus: Equatable {
    case ready
    case recording
    case transcribing
    case error(String)

    var isRecording: Bool {
        if case .recording = self { return true }
        return false
    }
}

/// Global app state shared across components
@MainActor
final class AppState: ObservableObject {
    static let shared = AppState()

    // MARK: - Published State
    @Published var status: AppStatus = .ready
    @Published var recordingMode: RecordingMode = .idle
    @Published var lastTranscription: String = ""
    @Published var isModelLoaded: Bool = false
    @Published var isDownloadingModel: Bool = false
    @Published var downloadProgress: Double = 0.0

    // MARK: - Settings
    @AppStorage("selectedModel") var selectedModel: String = "base"
    @AppStorage("autoPaste") var autoPaste: Bool = true
    @AppStorage("showNotifications") var showNotifications: Bool = true

    // MARK: - Services
    var fnKeyMonitor: FnKeyMonitor?
    var audioRecorder: AudioRecorder?
    var transcriptionService: TranscriptionService?
    var pasteService: PasteService?
    var commandManager: CommandManager?

    // Track if last transcription was a command
    @Published var lastWasCommand: Bool = false

    private init() {}

    // MARK: - State Management

    func startRecording(mode: RecordingMode) {
        guard status != .recording else { return }

        recordingMode = mode
        status = .recording

        Task {
            do {
                try await audioRecorder?.startRecording()
            } catch {
                status = .error("Failed to start recording: \(error.localizedDescription)")
            }
        }
    }

    func stopRecording() {
        guard status == .recording else { return }

        status = .transcribing

        Task {
            do {
                guard let audioURL = try await audioRecorder?.stopRecording() else {
                    throw RecordingError.noAudioFile
                }

                let transcription = try await transcriptionService?.transcribe(audioURL: audioURL) ?? ""

                await MainActor.run {
                    self.lastTranscription = transcription
                    self.status = .ready
                    self.recordingMode = .idle
                }

                // Check if transcription matches a command
                let wasCommand = await MainActor.run {
                    commandManager?.processTranscription(transcription) ?? false
                }

                await MainActor.run {
                    self.lastWasCommand = wasCommand
                }

                // Only paste if not a command and auto-paste is enabled
                if !wasCommand && autoPaste && !transcription.isEmpty {
                    try await pasteService?.paste(text: transcription)
                }

                // Clean up temp file
                try? FileManager.default.removeItem(at: audioURL)

            } catch {
                await MainActor.run {
                    self.status = .error("Transcription failed: \(error.localizedDescription)")
                    self.recordingMode = .idle
                }
            }
        }
    }

    func cancelRecording() {
        Task {
            await audioRecorder?.cancelRecording()
        }
        status = .ready
        recordingMode = .idle
    }
}

enum RecordingError: LocalizedError {
    case noAudioFile
    case permissionDenied
    case audioEngineError(String)

    var errorDescription: String? {
        switch self {
        case .noAudioFile:
            return "No audio file was recorded"
        case .permissionDenied:
            return "Microphone permission was denied"
        case .audioEngineError(let message):
            return "Audio engine error: \(message)"
        }
    }
}
