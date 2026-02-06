#!/bin/bash
# 系统通知脚本（跨平台）

MESSAGE="$1"
SEVERITY="${2:-info}"

if [ -z "$MESSAGE" ]; then
    exit 0
fi

if command -v osascript >/dev/null 2>&1; then
    # macOS
    python3 - <<'PY' "$MESSAGE" | osascript >/dev/null 2>&1 &
import json, sys
msg = sys.argv[1]
print(f'display notification {json.dumps(msg)} with title "Claude Code"')
PY
elif command -v terminal-notifier >/dev/null 2>&1; then
    terminal-notifier -title "Claude Code" -message "$MESSAGE" >/dev/null 2>&1 &
elif command -v notify-send >/dev/null 2>&1; then
    URGENCY="normal"
    [ "$SEVERITY" = "error" ] && URGENCY="critical"
    notify-send --urgency="$URGENCY" "Claude Code" "$MESSAGE" >/dev/null 2>&1 &
elif [ -x /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe ]; then
    # WSL: Windows toast - 使用 Base64 编码避免转义问题
    # 生成 PowerShell 脚本并用 -EncodedCommand 执行
    PS_SCRIPT=$(cat <<PSEOF
[Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
\$template = [Windows.UI.Notifications.ToastTemplateType]::ToastText02
\$xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent(\$template)
\$text = \$xml.GetElementsByTagName("text")
\$text.Item(0).AppendChild(\$xml.CreateTextNode("Claude Code")) | Out-Null
\$text.Item(1).AppendChild(\$xml.CreateTextNode("$MESSAGE")) | Out-Null
\$toast = [Windows.UI.Notifications.ToastNotification]::new(\$xml)
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("Claude Code").Show(\$toast)
PSEOF
)
    # 转换为 UTF-16LE Base64 编码
    ENCODED=$(echo "$PS_SCRIPT" | iconv -t UTF-16LE | base64 -w 0)
    /mnt/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -EncodedCommand "$ENCODED" >/dev/null 2>&1 &
else
    printf '\a' >/dev/null 2>&1 || true
    echo "[notify] $MESSAGE" >&2
fi

exit 0
