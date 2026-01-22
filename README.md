# VoiceToText

A native macOS menu bar app that records voice and transcribes to text using local Whisper AI. Triggered by the `fn` key.

**Privacy-first**: All transcription happens locally on your Mac using WhisperKit - no data is sent to the cloud.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue)
![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-Optimized-green)

## Features

- **Hold `fn`** - Record while held, release to transcribe & auto-paste
- **Double-tap `fn`** - Toggle recording mode (tap to start, tap to stop)
- **Voice Commands** - Say "open terminal", "run claude", etc. to execute actions
- **Custom Commands** - Add your own voice-triggered commands
- **Local & Private** - Uses WhisperKit (CoreML optimized for Apple Silicon)
- **Auto-paste** - Transcribed text automatically pastes into focused text field

## Requirements

- macOS 14.0 (Sonoma) or later
- Apple Silicon Mac (M1/M2/M3/M4)
- ~100MB disk space (for Whisper model)

## Installation

### Option 1: Build from Source

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/VoiceToText.git
   cd VoiceToText
   ```

2. **Build the app:**
   ```bash
   swift build -c release
   ```

3. **Create the app bundle:**
   ```bash
   mkdir -p "VoiceToText.app/Contents/MacOS"
   mkdir -p "VoiceToText.app/Contents/Resources"
   cp .build/release/VoiceToText "VoiceToText.app/Contents/MacOS/"
   cp Sources/VoiceToText/Resources/Info.plist "VoiceToText.app/Contents/"
   ```

4. **Run the app:**
   ```bash
   open VoiceToText.app
   ```

   Or copy to Applications:
   ```bash
   cp -r VoiceToText.app /Applications/
   ```

### Option 2: Run Directly (Development)

```bash
cd VoiceToText
swift run
```

## First Launch Setup

### 1. Grant Permissions

The app requires two permissions:

| Permission | Purpose | How to Grant |
|------------|---------|--------------|
| **Microphone** | Record your voice | Prompted automatically on first recording |
| **Accessibility** | Paste text & detect fn key | System Settings → Privacy & Security → Accessibility → Enable VoiceToText |

**Important:** If running via `swift run`, grant Accessibility permission to **Terminal** instead.

### 2. Download Whisper Model

On first transcription, the app will download the Whisper "base" model (~74MB). This happens automatically and only once.

## Usage

### Basic Transcription

1. **Hold-to-record:** Hold the `fn` key, speak, release to transcribe
2. **Toggle mode:** Double-tap `fn` to start recording, single-tap to stop

The transcribed text will automatically paste into whatever text field is focused.

### Voice Commands

Say these phrases to trigger actions:

| Trigger | Action |
|---------|--------|
| "open terminal" | Opens Terminal.app |
| "run claude" | Opens Terminal and runs `claude` |
| "open terminal and run claude" | Same as above |
| "open safari" | Opens Safari |
| "open finder" | Opens Finder |

### Adding Custom Commands

1. Click the mic icon in the menu bar
2. Click the ⌘ (command) icon
3. Click "Add Command"
4. Enter:
   - **Trigger phrase:** What you'll say (e.g., "launch my project")
   - **Action type:** Open App, Run Shell Command, Open URL, or Type Text
   - **Action value:** The specific action (e.g., `cd ~/myproject && code .`)

## Settings

Click the mic icon → gear icon to access settings:

- **Model Selection:** Choose Whisper model size (tiny/base/small/medium/large)
- **Auto-paste:** Toggle automatic pasting
- **Notifications:** Toggle system notifications

### Model Comparison

| Model | Size | Speed | Accuracy |
|-------|------|-------|----------|
| tiny | ~39MB | Fastest | Basic |
| base | ~74MB | Fast | Good (default) |
| small | ~244MB | Medium | Better |
| medium | ~769MB | Slow | High |
| large-v3 | ~1.5GB | Slowest | Best |

## Troubleshooting

### App not responding to fn key
- Ensure Accessibility permission is granted
- If using `swift run`, grant permission to Terminal
- Restart the app after granting permissions

### Transcription not pasting
- Check Accessibility permission is enabled
- Make sure a text field is focused before recording

### Model loading slowly
- First launch compiles the CoreML model (takes 30-60 seconds)
- Subsequent launches are faster

### "Permission denied" errors
- For shell commands, the app uses AppleScript to control Terminal
- Grant Automation permission when prompted

## Architecture

```
VoiceToText/
├── Package.swift
├── Sources/VoiceToText/
│   ├── App/
│   │   ├── VoiceToTextApp.swift      # Entry point
│   │   ├── AppDelegate.swift         # Menu bar setup
│   │   └── AppState.swift            # Global state
│   ├── Core/
│   │   ├── FnKeyMonitor.swift        # Global fn key detection
│   │   ├── GestureDetector.swift     # Hold vs double-tap
│   │   ├── AudioRecorder.swift       # 16kHz mono recording
│   │   ├── TranscriptionService.swift # WhisperKit integration
│   │   ├── CommandManager.swift      # Voice commands
│   │   └── PasteService.swift        # Cmd+V simulation
│   ├── UI/
│   │   ├── MenuBarView.swift
│   │   ├── SettingsView.swift
│   │   ├── CommandsView.swift
│   │   └── RecordingIndicator.swift
│   └── Utilities/
│       └── PermissionManager.swift
```

## Dependencies

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) - Local speech recognition

## Privacy

- **No cloud services** - All transcription happens on-device
- **No data collection** - Your voice and text never leave your Mac
- **No account required** - Works completely offline after model download

## Limitations

- Cannot be sandboxed (CGEvent paste requires Accessibility)
- Distribute outside Mac App Store only
- Apple Silicon required (WhisperKit uses CoreML)

## License

MIT License - See [LICENSE](LICENSE) for details

## Acknowledgments

- [WhisperKit](https://github.com/argmaxinc/WhisperKit) by Argmax for the incredible local Whisper implementation
- [OpenAI Whisper](https://github.com/openai/whisper) for the original model
