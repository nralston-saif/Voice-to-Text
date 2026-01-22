import SwiftUI

/// Main menu bar popover view
struct MenuBarView: View {
    @ObservedObject private var appState = AppState.shared
    @State private var showSettings = false
    @State private var showCommands = false

    var body: some View {
        VStack(spacing: 16) {
            // Header
            HStack {
                Text("Voice to Text")
                    .font(.headline)
                Spacer()
                Button(action: { showCommands.toggle() }) {
                    Image(systemName: "command")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                .help("Voice Commands")
                Button(action: { showSettings.toggle() }) {
                    Image(systemName: "gear")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }

            Divider()

            // Status indicator
            RecordingIndicator()

            // Instructions
            instructionsView

            // Last transcription
            if !appState.lastTranscription.isEmpty {
                lastTranscriptionView
            }

            Divider()

            // Permissions status
            permissionsView

            Divider()

            // Footer buttons
            footerView
        }
        .padding()
        .frame(width: 300)
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .sheet(isPresented: $showCommands) {
            if let commandManager = appState.commandManager {
                CommandsView(commandManager: commandManager)
            }
        }
    }

    private var instructionsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How to use:")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.tap.fill")
                    .foregroundColor(.blue)
                VStack(alignment: .leading) {
                    Text("Hold fn")
                        .fontWeight(.medium)
                    Text("Record while held, release to transcribe")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.tap.fill")
                    .foregroundColor(.green)
                VStack(alignment: .leading) {
                    Text("Double-tap fn")
                        .fontWeight(.medium)
                    Text("Toggle recording on/off")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var lastTranscriptionView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Last transcription:")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                if appState.lastWasCommand {
                    Text("(Command)")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }
            }

            Text(appState.lastTranscription)
                .font(.body)
                .lineLimit(3)
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(appState.lastWasCommand ? Color.blue.opacity(0.1) : Color.secondary.opacity(0.1))
                .cornerRadius(8)

            Button("Copy") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(appState.lastTranscription, forType: .string)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }

    private var permissionsView: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Permissions")
                .font(.subheadline)
                .foregroundColor(.secondary)

            HStack {
                Image(systemName: "mic.fill")
                Text("Microphone")
                Spacer()
                PermissionStatusBadge(granted: PermissionManager.checkMicrophonePermission())
            }

            HStack {
                Image(systemName: "hand.raised.fill")
                Text("Accessibility")
                Spacer()
                PermissionStatusBadge(granted: PasteService.checkAccessibilityPermission())
            }

            if !PasteService.checkAccessibilityPermission() {
                Button("Grant Accessibility Access") {
                    PasteService.requestAccessibilityPermission()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
    }

    private var footerView: some View {
        HStack {
            if appState.isDownloadingModel {
                ProgressView(value: appState.downloadProgress)
                    .frame(width: 100)
                Text("Downloading model...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if !appState.isModelLoaded {
                HStack(spacing: 4) {
                    ProgressView()
                        .controlSize(.small)
                    Text("Loading model...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            } else {
                Text("Model: \(appState.selectedModel)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
    }
}

struct PermissionStatusBadge: View {
    let granted: Bool

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: granted ? "checkmark.circle.fill" : "xmark.circle.fill")
            Text(granted ? "Granted" : "Required")
        }
        .font(.caption)
        .foregroundColor(granted ? .green : .orange)
    }
}

