# Claude Code Notifications Plugin

Smart notifications for [Claude Code](https://docs.anthropic.com/en/docs/claude-code) — sound and system alerts **only when user intervention is needed**.

## Features

- **Intervention-only alerts**: Notifies you only when Claude Code needs your input (permission requests, idle prompts). No noise from routine tool calls.
- **Environment awareness**: Notification messages include the source environment (e.g. `[Cursor myproject]`, `[iTerm2/tmux:dev app]`) so you know which window to switch to.
- **Cross-platform**: Works on macOS, Linux, and WSL2 (Windows Subsystem for Linux).
- **Dual alerts**: Sound notification + system desktop notification (toast).
- **Configurable**: Customize notification types, sounds, messages, and volume.

## How It Works

This plugin uses Claude Code's [hooks system](https://docs.anthropic.com/en/docs/claude-code/hooks) to listen for events that require user attention:

| Hook | Event | Description |
|------|-------|-------------|
| `PermissionRequest` | Any tool needs approval | Claude Code asks for permission to run a command, write a file, etc. |
| `Notification` | `permission_prompt` | Permission prompt notification from Claude Code |
| `Notification` | `idle_prompt` | Claude Code is idle and waiting for user input |

## Installation

### Quick Install

```bash
git clone https://github.com/wuqiangxjtu/claude-code-notifications.git \
  ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0

cd ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0
bash install.sh
```

### Manual Install

1. Clone the repository:

```bash
git clone https://github.com/wuqiangxjtu/claude-code-notifications.git \
  ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0
```

2. Ensure scripts are executable:

```bash
chmod +x ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0/scripts/*.sh
```

3. (Optional) Create a notification config file:

```bash
cat > ~/.claude/notification-config.json << 'EOF'
{
  "notifications": {
    "confirmation": {
      "enabled": ["sound", "system"],
      "sound": "builtin:confirmation.wav",
      "message": "Claude Code needs your confirmation"
    },
    "taskCompleted": {
      "enabled": ["sound", "system"],
      "sound": "builtin:success.wav",
      "message": "Task completed"
    },
    "taskFailed": {
      "enabled": [],
      "sound": "builtin:failure.wav",
      "message": "Task failed"
    }
  },
  "sound": {
    "volume": 0.7,
    "player": "auto"
  }
}
EOF
```

## Configuration

The plugin can be configured via `~/.claude/notification-config.json`.

### Notification Types

| Type | Description | Default |
|------|-------------|---------|
| `confirmation` | Permission requests and idle prompts | Enabled (sound + system) |
| `taskCompleted` | Task completion | Enabled (sound + system) |
| `taskFailed` | Task failure | Disabled |

### Options

Each notification type supports:

- **`enabled`**: Array of delivery methods — `"sound"`, `"system"`, `"vscode"`, or `[]` to disable.
- **`sound`**: Sound file. Use `"builtin:<name>.wav"` for bundled sounds, or an absolute path for custom sounds.
- **`message`**: Default message template.

### Sound Settings

```json
{
  "sound": {
    "volume": 0.7,
    "player": "auto"
  }
}
```

- **`volume`**: Float between 0.0 and 1.0.
- **`player`**: Audio player to use. `"auto"` detects the best available player.

## Environment Detection

The plugin automatically detects your working environment and includes it in notification messages:

| Environment | Detection Method |
|-------------|-----------------|
| Cursor | `$CURSOR_AGENT` env var |
| VS Code | `$VSCODE_PID` or `$VSCODE_IPC_HOOK_CLI` env var |
| iTerm2 | `$TERM_PROGRAM = iTerm.app` |
| Windows Terminal | `$WT_SESSION` env var |
| WezTerm | `$TERM_PROGRAM = WezTerm` |
| Alacritty | `$TERM_PROGRAM = alacritty` |
| tmux | `$TMUX` env var (includes session name) |

Example notification messages:
- `[Cursor myproject] Bash command needs confirmation`
- `[iTerm2/tmux:dev webapp] Claude Code needs your input`

## Supported Audio Players

The plugin auto-detects available audio players in this order:

| Player | Platform | Package |
|--------|----------|---------|
| `afplay` | macOS | Built-in |
| `paplay` | Linux | `pulseaudio-utils` |
| `play` | Linux | `sox` |
| `ffplay` | Linux | `ffmpeg` |
| `mpv` | Linux | `mpv` |
| PowerShell | WSL2 | Built-in (via Windows) |
| `rundll32` | WSL2 | Built-in (via Windows, beep fallback) |

## System Notification Support

| Method | Platform | Package |
|--------|----------|---------|
| `osascript` | macOS | Built-in |
| `terminal-notifier` | macOS | `brew install terminal-notifier` |
| `notify-send` | Linux | `libnotify-bin` |
| PowerShell Toast | WSL2 | Built-in (via Windows) |

## Troubleshooting

### No sound playing

1. Check if an audio player is available:

```bash
which afplay paplay play ffplay mpv 2>/dev/null
```

2. On Linux, install one:

```bash
# Debian/Ubuntu
sudo apt install pulseaudio-utils
# or
sudo apt install sox
```

3. On WSL2, sound plays through Windows PowerShell automatically.

### No desktop notification

1. On Linux, install `libnotify`:

```bash
sudo apt install libnotify-bin
```

2. On macOS, notifications work via built-in `osascript`. Optionally install `terminal-notifier`:

```bash
brew install terminal-notifier
```

3. On WSL2, toast notifications are sent via PowerShell.

### Notifications not triggering

1. Verify the plugin is installed in the correct path.
2. Check that scripts have execute permission:

```bash
ls -la ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0/scripts/
```

3. Test the notification script manually:

```bash
echo '{}' | bash ~/.claude/plugins/cache/wuqiangxjtu/notifications/1.0.0/scripts/notify.sh confirmation
```

## Project Structure

```
claude-code-notifications/
├── .claude-plugin/
│   └── plugin.json          # Plugin metadata
├── hooks/
│   └── hooks.json            # Hook event configuration
├── scripts/
│   ├── notify.sh             # Main notification handler
│   ├── play-sound.sh         # Cross-platform audio player
│   └── system-notify.sh      # Cross-platform desktop notification
├── assets/
│   └── sounds/
│       ├── confirmation.wav   # Permission request sound
│       ├── success.wav        # Task completion sound
│       └── failure.wav        # Task failure sound
├── install.sh                 # Installation helper script
├── LICENSE
├── CHANGELOG.md
└── README.md
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
