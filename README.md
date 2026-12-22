# Helldivers 2 One Key Stratagem

English | [简体中文](README.zh.md)

A **Windows helper for Helldivers 2** that lets you call stratagems with a single hotkey or voice command — complete with customizable loadout presets, wake-up word calibration, custom voice aliases, and optional TTS callout feedback.

**Download**: [Windows Installer (install.cmd)](https://github.com/tifish/Helldivers2OneKeyStratagem/releases/download/latest/install.cmd) | [Windows Portable (zip)](https://github.com/tifish/Helldivers2OneKeyStratagem/releases/download/latest/Helldivers2OneKeyStratagem-win-x64.zip)

## Key Features

### One-Key Hotkey Stratagem Calling
- **Fast Single-Key Triggers**: Bind stratagems to hotkeys and automatically send the configured in-game hold key plus directional sequence (WASD or Arrow keys — Arrow keys are recommended so you can call while sprinting).
- **Loadout Presets**: Save, switch, and delete multiple stratagem loadout configurations for different mission types.

### Voice-Activated Calling & Calibration
- **Hands-Free Voice Commands**: Call any stratagem through your microphone, and optionally assign hotkey slots by voice.
- **Accuracy Controls**: Configure an optional wake-up word, run the 3-step voice confidence calibration dialog, pick a specific microphone, and right-click any stratagem to customize its voice aliases.
- **Floating Recognition Overlay**: Optional speech recognition info window with click-through support so you can verify live recognition results in game.

### Voice Feedback, Bilingual UI & Auto-Updates
- **Spoken Confirmation**: Plays the stratagem name when called with selectable voice packs.
- **English / Chinese UI & Speech**: Independent UI language and speech recognition language selection.
- **Dual-Mirror Auto-Updates**: Built-in update checker using Tencent CNB and GitHub mirrors with SHA-256 verification.

## Usage Notes

- Match the trigger key and direction keys (`WASD` or `Arrow Keys`) with your in-game bindings, and set the stratagem menu key to **Hold** in Helldivers 2.
- Requires the .NET 10 runtime on Windows x64 (`install.cmd` and `Setup.cmd` can install it automatically if missing).

## Development & License

Built with .NET 10 + Avalonia (`Helldivers2OneKeyStratagem.sln`).

License: [Apache-2.0](LICENSE)
