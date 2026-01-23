import SwiftUI

/// View for managing voice commands
struct CommandsView: View {
    @ObservedObject var commandManager: CommandManager
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddCommand = false
    @State private var editingCommand: VoiceCommand?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Voice Commands")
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
            .padding()

            Divider()

            // Commands list
            if commandManager.commands.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "command.circle")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    Text("No commands yet")
                        .font(.headline)
                    Text("Add voice commands to control your Mac")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(commandManager.commands) { command in
                        CommandRow(command: command, onEdit: {
                            editingCommand = command
                        }, onToggle: { enabled in
                            var updated = command
                            updated.isEnabled = enabled
                            commandManager.updateCommand(updated)
                        })
                    }
                    .onDelete(perform: commandManager.deleteCommand)
                }
                .listStyle(.plain)
            }

            Divider()

            // Footer
            HStack {
                Button("Reset to Defaults") {
                    commandManager.resetToDefaults()
                }
                .buttonStyle(.bordered)
                .controlSize(.small)

                Spacer()

                Button(action: { showingAddCommand = true }) {
                    Label("Add Command", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
            .padding()
        }
        .frame(width: 400, height: 500)
        .sheet(isPresented: $showingAddCommand) {
            AddCommandView(commandManager: commandManager)
        }
        .sheet(item: $editingCommand) { command in
            EditCommandView(commandManager: commandManager, command: command)
        }
    }
}

struct CommandRow: View {
    let command: VoiceCommand
    let onEdit: () -> Void
    let onToggle: (Bool) -> Void

    @State private var isEnabled: Bool

    init(command: VoiceCommand, onEdit: @escaping () -> Void, onToggle: @escaping (Bool) -> Void) {
        self.command = command
        self.onEdit = onEdit
        self.onToggle = onToggle
        self._isEnabled = State(initialValue: command.isEnabled)
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("\"\(command.trigger)\"")
                    .font(.headline)
                if !command.aliases.isEmpty {
                    Text("+ \(command.aliases.joined(separator: ", "))")
                        .font(.caption2)
                        .foregroundColor(.blue)
                }
                Text(command.action.displayName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Toggle("", isOn: $isEnabled)
                .toggleStyle(.switch)
                .labelsHidden()
                .onChange(of: isEnabled) { _, newValue in
                    onToggle(newValue)
                }

            Button(action: onEdit) {
                Image(systemName: "pencil.circle")
                    .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

struct AddCommandView: View {
    @ObservedObject var commandManager: CommandManager
    @Environment(\.dismiss) private var dismiss

    @State private var trigger = ""
    @State private var actionType: ActionType = .openApp
    @State private var actionValue = ""

    enum ActionType: String, CaseIterable {
        case openApp = "Open App"
        case runShell = "Run Shell Command"
        case openURL = "Open URL"
        case typeText = "Type Text"
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Add Voice Command")
                .font(.headline)

            Form {
                TextField("Trigger phrase (e.g., \"open terminal\")", text: $trigger)

                Picker("Action type", selection: $actionType) {
                    ForEach(ActionType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }

                switch actionType {
                case .openApp:
                    TextField("Bundle ID (e.g., com.apple.Terminal)", text: $actionValue)
                    Text("Common: com.apple.Terminal, com.apple.Safari, com.apple.finder")
                        .font(.caption)
                        .foregroundColor(.secondary)
                case .runShell:
                    TextField("Shell command (e.g., claude)", text: $actionValue)
                case .openURL:
                    TextField("URL (e.g., https://google.com)", text: $actionValue)
                case .typeText:
                    TextField("Text to type", text: $actionValue)
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(.bordered)

                Spacer()

                Button("Add") {
                    let action: CommandAction
                    switch actionType {
                    case .openApp:
                        action = .openApp(bundleId: actionValue)
                    case .runShell:
                        action = .runShellCommand(command: actionValue)
                    case .openURL:
                        action = .openURL(url: actionValue)
                    case .typeText:
                        action = .typeText(text: actionValue)
                    }

                    let command = VoiceCommand(trigger: trigger, action: action)
                    commandManager.addCommand(command)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(trigger.isEmpty || actionValue.isEmpty)
            }
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}

struct EditCommandView: View {
    @ObservedObject var commandManager: CommandManager
    let command: VoiceCommand
    @Environment(\.dismiss) private var dismiss

    @State private var trigger: String
    @State private var actionType: AddCommandView.ActionType
    @State private var actionValue: String

    init(commandManager: CommandManager, command: VoiceCommand) {
        self.commandManager = commandManager
        self.command = command
        self._trigger = State(initialValue: command.trigger)

        switch command.action {
        case .openApp(let bundleId):
            self._actionType = State(initialValue: .openApp)
            self._actionValue = State(initialValue: bundleId)
        case .runShellCommand(let cmd):
            self._actionType = State(initialValue: .runShell)
            self._actionValue = State(initialValue: cmd)
        case .openURL(let url):
            self._actionType = State(initialValue: .openURL)
            self._actionValue = State(initialValue: url)
        case .typeText(let text):
            self._actionType = State(initialValue: .typeText)
            self._actionValue = State(initialValue: text)
        }
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Edit Command")
                .font(.headline)

            Form {
                TextField("Trigger phrase", text: $trigger)

                Picker("Action type", selection: $actionType) {
                    ForEach(AddCommandView.ActionType.allCases, id: \.self) { type in
                        Text(type.rawValue).tag(type)
                    }
                }

                switch actionType {
                case .openApp:
                    TextField("Bundle ID", text: $actionValue)
                case .runShell:
                    TextField("Shell command", text: $actionValue)
                case .openURL:
                    TextField("URL", text: $actionValue)
                case .typeText:
                    TextField("Text to type", text: $actionValue)
                }
            }
            .formStyle(.grouped)

            HStack {
                Button("Cancel") { dismiss() }
                    .buttonStyle(.bordered)

                Spacer()

                Button("Save") {
                    let action: CommandAction
                    switch actionType {
                    case .openApp:
                        action = .openApp(bundleId: actionValue)
                    case .runShell:
                        action = .runShellCommand(command: actionValue)
                    case .openURL:
                        action = .openURL(url: actionValue)
                    case .typeText:
                        action = .typeText(text: actionValue)
                    }

                    var updated = command
                    updated.trigger = trigger
                    updated.action = action
                    commandManager.updateCommand(updated)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(trigger.isEmpty || actionValue.isEmpty)
            }
        }
        .padding()
        .frame(width: 400, height: 300)
    }
}
