#!/bin/bash
# Claude Code Notifications Plugin - Installer
# https://github.com/wuqiangxjtu/claude-code-notifications

set -e

PLUGIN_DIR="$(cd "$(dirname "$0")" && pwd)"
CONFIG_FILE="$HOME/.claude/notification-config.json"

echo "=== Claude Code Notifications Plugin Installer ==="
echo ""

# 1. Ensure scripts are executable
echo "[1/3] Setting script permissions..."
chmod +x "$PLUGIN_DIR/scripts/"*.sh
echo "  Done."

# 2. Check system dependencies
echo ""
echo "[2/3] Checking system dependencies..."

# Audio player
AUDIO_OK=false
for player in afplay paplay play ffplay mpv; do
    if command -v "$player" >/dev/null 2>&1; then
        echo "  Audio player: $player (found)"
        AUDIO_OK=true
        break
    fi
done

# WSL PowerShell fallback
if [ "$AUDIO_OK" = false ] && [ -x /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe ]; then
    echo "  Audio player: PowerShell (WSL2)"
    AUDIO_OK=true
fi

if [ "$AUDIO_OK" = false ]; then
    echo "  WARNING: No audio player found. Sound notifications will not work."
    echo "  Install one of: pulseaudio-utils, sox, ffmpeg, mpv"
fi

# System notification
NOTIFY_OK=false
if command -v osascript >/dev/null 2>&1; then
    echo "  System notification: osascript (macOS)"
    NOTIFY_OK=true
elif command -v terminal-notifier >/dev/null 2>&1; then
    echo "  System notification: terminal-notifier (macOS)"
    NOTIFY_OK=true
elif command -v notify-send >/dev/null 2>&1; then
    echo "  System notification: notify-send (Linux)"
    NOTIFY_OK=true
elif [ -x /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe ]; then
    echo "  System notification: PowerShell Toast (WSL2)"
    NOTIFY_OK=true
fi

if [ "$NOTIFY_OK" = false ]; then
    echo "  WARNING: No notification tool found. Desktop notifications will not work."
    echo "  Install one of: libnotify-bin (Linux), terminal-notifier (macOS)"
fi

# Python3 (used for JSON parsing fallback)
if command -v python3 >/dev/null 2>&1; then
    echo "  Python3: found"
elif command -v jq >/dev/null 2>&1; then
    echo "  jq: found (used for JSON parsing)"
else
    echo "  WARNING: Neither python3 nor jq found. JSON parsing in notifications may not work."
fi

# 3. Create config file if not exists
echo ""
echo "[3/3] Checking notification config..."

if [ -f "$CONFIG_FILE" ]; then
    echo "  Config file already exists: $CONFIG_FILE"
    echo "  Skipping creation to preserve your settings."
else
    mkdir -p "$(dirname "$CONFIG_FILE")"
    cat > "$CONFIG_FILE" << 'EOF'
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
    echo "  Created config: $CONFIG_FILE"
fi

echo ""
echo "=== Installation complete! ==="
echo ""
echo "Plugin location: $PLUGIN_DIR"
echo "Config file: $CONFIG_FILE"
echo ""
echo "To test notifications, run:"
echo "  echo '{}' | bash $PLUGIN_DIR/scripts/notify.sh confirmation"
