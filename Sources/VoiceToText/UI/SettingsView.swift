import SwiftUI

/// Settings view for configuring the app
struct SettingsView: View {
    @ObservedObject private var appState = AppState.shared
    @Environment(\.dismiss) private var dismiss
    @State private var isChangingModel = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.title2)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // Model selection
            VStack(alignment: .leading, spacing: 12) {
                Text("Whisper Model")
                    .font(.headline)

                Text("Larger models are more accurate but slower and use more memory.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Picker("Model", selection: $appState.selectedModel) {
                    ForEach(TranscriptionService.availableModels, id: \.self) { model in
                        Text(modelDisplayName(model))
                            .tag(model)
                    }
                }
                .pickerStyle(.menu)
                .disabled(isChangingModel)
                .onChange(of: appState.selectedModel) { _, newModel in
                    loadNewModel(newModel)
                }

                if isChangingModel {
                    HStack {
                        ProgressView()
                            .controlSize(.small)
                        Text("Loading model...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // Behavior settings
            VStack(alignment: .leading, spacing: 12) {
                Text("Behavior")
                    .font(.headline)

                Toggle("Auto-paste transcription", isOn: $appState.autoPaste)
                    .toggleStyle(.switch)

                Text("Automatically paste transcribed text into the focused text field.")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Toggle("Show notifications", isOn: $appState.showNotifications)
                    .toggleStyle(.switch)

                Text("Show system notifications for transcription results.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            // About section
            VStack(alignment: .leading, spacing: 8) {
                Text("About")
                    .font(.headline)

                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Powered by")
                    Spacer()
                    Text("WhisperKit")
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Spacer()
        }
        .padding()
        .frame(width: 350, height: 450)
    }

    private func modelDisplayName(_ model: String) -> String {
        switch model {
        case "tiny":
            return "Tiny (~39MB) - Fastest"
        case "base":
            return "Base (~74MB) - Balanced"
        case "small":
            return "Small (~244MB) - Better"
        case "medium":
            return "Medium (~769MB) - High"
        case "large-v3":
            return "Large V3 (~1.5GB) - Best"
        default:
            return model.capitalized
        }
    }

    private func loadNewModel(_ model: String) {
        isChangingModel = true

        Task {
            do {
                await MainActor.run {
                    appState.isModelLoaded = false
                }

                try await appState.transcriptionService?.loadModel(named: model)

                await MainActor.run {
                    appState.isModelLoaded = true
                    isChangingModel = false
                }
            } catch {
                await MainActor.run {
                    appState.status = .error("Failed to load model: \(error.localizedDescription)")
                    isChangingModel = false
                }
            }
        }
    }
}

