#!/bin/bash
# 声音播放脚本 - 自动检测系统音频播放器

SOUND_FILE="$1"
VOLUME="${2:-0.7}"

if [ ! -f "$SOUND_FILE" ]; then
    echo "Sound file not found: $SOUND_FILE" >&2
    exit 1
fi

# 规范化音量
VOLUME=$(python3 - <<'PY' "$VOLUME" 2>/dev/null || echo "0.7"
import sys
try:
    v=float(sys.argv[1])
except Exception:
    v=0.7
v = 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)
print(v)
PY
)

# 检测系统并使用合适的播放器
if command -v afplay &> /dev/null; then
    # macOS
    afplay -v "$VOLUME" "$SOUND_FILE" &
elif command -v paplay &> /dev/null; then
    # Linux (PulseAudio)
    VOL=$(python3 -c "import sys; print(int(float(sys.argv[1]) * 65536))" "$VOLUME")
    paplay --volume="$VOL" "$SOUND_FILE" &
elif command -v play &> /dev/null; then
    # Linux (SoX)
    play -q -v "$VOLUME" "$SOUND_FILE" &
elif command -v ffplay &> /dev/null; then
    VOL=$(python3 -c "import sys; print(int(float(sys.argv[1]) * 100))" "$VOLUME")
    ffplay -nodisp -autoexit -loglevel error -volume "$VOL" "$SOUND_FILE" >/dev/null 2>&1 &
elif command -v mpv &> /dev/null; then
    VOL=$(python3 -c "import sys; print(int(float(sys.argv[1]) * 100))" "$VOLUME")
    mpv --no-video --volume="$VOL" "$SOUND_FILE" >/dev/null 2>&1 &
elif [ -x /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe ]; then
    # WSL: 使用 PowerShell 播放 wav 文件
    WIN_PATH=$(wslpath -w "$SOUND_FILE" 2>/dev/null)
    if [ -n "$WIN_PATH" ]; then
        /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -Command \
          "(New-Object Media.SoundPlayer '$WIN_PATH').PlaySync()" >/dev/null 2>&1 &
    else
        /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -Command \
          "[console]::Beep(880,200)" >/dev/null 2>&1 &
    fi
elif [ -x /mnt/c/Windows/System32/rundll32.exe ]; then
    /mnt/c/Windows/System32/rundll32.exe user32.dll,MessageBeep >/dev/null 2>&1 &
else
    echo "No supported audio player found" >&2
    exit 1
fi

exit 0
