# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2025-02-05

### Added

- Intervention-only notifications: alerts on `PermissionRequest` and `idle_prompt` events
- Environment detection: identifies Cursor, VS Code, iTerm2, Windows Terminal, WezTerm, Alacritty, and tmux sessions
- Project name extraction from working directory, included in notification messages
- Cross-platform sound playback: afplay (macOS), paplay/play/ffplay/mpv (Linux), PowerShell (WSL2)
- Cross-platform desktop notifications: osascript (macOS), terminal-notifier (macOS), notify-send (Linux), PowerShell Toast (WSL2)
- User-configurable notification settings via `~/.claude/notification-config.json`
- Three bundled notification sounds: confirmation, success, failure
- Permission request detail extraction: shows tool name and command in notification
- Installation helper script with dependency checking
