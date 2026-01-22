import Foundation
import AppKit

/// A voice command that triggers an action
struct VoiceCommand: Identifiable, Codable, Equatable {
    var id: UUID
    var trigger: String          // The phrase to listen for (e.g., "open terminal")
    var action: CommandAction
    var isEnabled: Bool

    init(id: UUID = UUID(), trigger: String, action: CommandAction, isEnabled: Bool = true) {
        self.id = id
        self.trigger = trigger.lowercased()
        self.action = action
        self.isEnabled = isEnabled
    }
}

/// Types of actions a command can perform
enum CommandAction: Codable, Equatable {
    case openApp(bundleId: String)           // Open an application
    case runShellCommand(command: String)    // Run a shell command
    case openURL(url: String)                // Open a URL
    case typeText(text: String)              // Type specific text

    var displayName: String {
        switch self {
        case .openApp(let bundleId):
            return "Open \(bundleId)"
        case .runShellCommand(let command):
            return "Run: \(command)"
        case .openURL(let url):
            return "Open URL: \(url)"
        case .typeText(let text):
            return "Type: \(text)"
        }
    }
}

/// Manages voice commands - detection and execution
@MainActor
final class CommandManager: ObservableObject {
    @Published var commands: [VoiceCommand] = []

    private let storageKey = "voiceCommands"

    init() {
        loadCommands()
        if commands.isEmpty {
            loadDefaultCommands()
        }
    }

    // MARK: - Command Detection

    /// Check if transcription contains a command and execute it
    /// Returns true if a command was executed, false if text should be pasted normally
    func processTranscription(_ text: String) -> Bool {
        let lowercased = text.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)

        for command in commands where command.isEnabled {
            if lowercased.contains(command.trigger) {
                execute(command)
                return true
            }
        }
        return false
    }

    // MARK: - Command Execution

    func execute(_ command: VoiceCommand) {
        switch command.action {
        case .openApp(let bundleId):
            openApplication(bundleId: bundleId)

        case .runShellCommand(let shellCommand):
            runShellCommand(shellCommand)

        case .openURL(let urlString):
            if let url = URL(string: urlString) {
                NSWorkspace.shared.open(url)
            }

        case .typeText(let text):
            Task {
                let pasteService = PasteService()
                try? await pasteService.paste(text: text)
            }
        }
    }

    private func openApplication(bundleId: String) {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) {
            NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
        }
    }

    private func runShellCommand(_ command: String) {
        // Open Terminal and run the command
        let script = """
        tell application "Terminal"
            activate
            do script "\(command.replacingOccurrences(of: "\"", with: "\\\""))"
        end tell
        """

        if let appleScript = NSAppleScript(source: script) {
            var error: NSDictionary?
            appleScript.executeAndReturnError(&error)
            if let error = error {
                print("AppleScript error: \(error)")
            }
        }
    }

    // MARK: - Command Management

    func addCommand(_ command: VoiceCommand) {
        commands.append(command)
        saveCommands()
    }

    func updateCommand(_ command: VoiceCommand) {
        if let index = commands.firstIndex(where: { $0.id == command.id }) {
            commands[index] = command
            saveCommands()
        }
    }

    func deleteCommand(_ command: VoiceCommand) {
        commands.removeAll { $0.id == command.id }
        saveCommands()
    }

    func deleteCommand(at offsets: IndexSet) {
        commands.remove(atOffsets: offsets)
        saveCommands()
    }

    // MARK: - Persistence

    private func saveCommands() {
        if let data = try? JSONEncoder().encode(commands) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func loadCommands() {
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decoded = try? JSONDecoder().decode([VoiceCommand].self, from: data) {
            commands = decoded
        }
    }

    private func loadDefaultCommands() {
        commands = [
            VoiceCommand(
                trigger: "open terminal",
                action: .openApp(bundleId: "com.apple.Terminal")
            ),
            VoiceCommand(
                trigger: "run claude",
                action: .runShellCommand(command: "claude")
            ),
            VoiceCommand(
                trigger: "open terminal and run claude",
                action: .runShellCommand(command: "claude")
            ),
            VoiceCommand(
                trigger: "open safari",
                action: .openApp(bundleId: "com.apple.Safari")
            ),
            VoiceCommand(
                trigger: "open finder",
                action: .openApp(bundleId: "com.apple.finder")
            ),
            VoiceCommand(
                trigger: "search google",
                action: .openURL(url: "https://google.com")
            )
        ]
        saveCommands()
    }

    func resetToDefaults() {
        loadDefaultCommands()
    }
}
