import Foundation
import WhisperKit

/// Transcription service using WhisperKit for local speech-to-text
actor TranscriptionService {
    private var whisperKit: WhisperKit?
    private var isModelLoaded = false

    /// Available Whisper models
    static let availableModels = [
        "tiny",      // ~39MB, fastest, lower accuracy
        "base",      // ~74MB, good balance (default)
        "small",     // ~244MB, better accuracy
        "medium",    // ~769MB, high accuracy
        "large-v3"   // ~1.5GB, best accuracy
    ]

    init() {}

    /// Load a Whisper model by name
    func loadModel(named modelName: String) async throws {
        // WhisperKit will download the model if not cached
        let config = WhisperKitConfig(
            model: modelName,
            verbose: false,
            logLevel: .error,
            prewarm: true,
            load: true,
            download: true
        )

        whisperKit = try await WhisperKit(config)
        isModelLoaded = true
    }

    /// Transcribe audio from a file URL
    func transcribe(audioURL: URL) async throws -> String {
        guard let whisper = whisperKit, isModelLoaded else {
            throw TranscriptionError.modelNotLoaded
        }

        // Transcribe the audio file
        let results = try await whisper.transcribe(audioPath: audioURL.path)

        // Combine all segments into a single string
        let transcription = results
            .compactMap { $0.text }
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        return transcription
    }

    /// Check if a model is loaded
    func checkModelLoaded() -> Bool {
        return isModelLoaded
    }

    /// Unload the current model to free memory
    func unloadModel() {
        whisperKit = nil
        isModelLoaded = false
    }
}

enum TranscriptionError: LocalizedError {
    case modelNotLoaded
    case transcriptionFailed(String)

    var errorDescription: String? {
        switch self {
        case .modelNotLoaded:
            return "Whisper model is not loaded"
        case .transcriptionFailed(let message):
            return "Transcription failed: \(message)"
        }
    }
}
