#!/bin/bash
# 通知处理脚本 - 使用插件本地资源
# 用法: notify.sh <type> [plugin_root]
#   type: confirmation | taskCompleted | taskFailed
#   plugin_root: 插件根目录（可选，默认从 CLAUDE_PLUGIN_ROOT 环境变量获取）
#
# 从 stdin 读取 Claude Code hook 输入（JSON 格式）

NOTIFICATION_TYPE="$1"
PLUGIN_ROOT="${2:-${CLAUDE_PLUGIN_ROOT:-$(dirname "$(dirname "$(realpath "$0")")")}}"

SCRIPTS_DIR="$PLUGIN_ROOT/scripts"
SOUNDS_DIR="$PLUGIN_ROOT/assets/sounds"

# 读取 stdin 中的 JSON 输入
INPUT_JSON=""
if [ ! -t 0 ]; then
    INPUT_JSON=$(cat)
fi

# 从 JSON 提取字段的辅助函数
get_json_field() {
    local field="$1"
    local json="$2"
    
    if command -v jq >/dev/null 2>&1; then
        echo "$json" | jq -r ".$field // empty" 2>/dev/null
    elif command -v python3 >/dev/null 2>&1; then
        echo "$json" | python3 -c "
import sys, json
try:
    data = json.load(sys.stdin)
    val = data.get('$field', '')
    if val:
        print(val)
except:
    pass
" 2>/dev/null
    fi
}

# 从 transcript 获取最后消息的辅助函数
get_last_exchange() {
    local transcript_path="$1"
    local max_chars="${2:-100}"
    
    if [ -z "$transcript_path" ] || [ ! -f "$transcript_path" ]; then
        return
    fi
    
    if command -v python3 >/dev/null 2>&1; then
        python3 -c "
import json
import sys

transcript_path = '$transcript_path'
max_chars = $max_chars

try:
    # 读取 JSONL 文件的最后几行
    with open(transcript_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()
    
    last_user = ''
    last_assistant = ''
    
    # 从后往前找最后的 user 和 assistant 消息
    for line in reversed(lines):
        try:
            entry = json.loads(line.strip())
            role = entry.get('role', '')
            
            if role == 'assistant' and not last_assistant:
                # 提取 assistant 消息内容
                content = entry.get('content', [])
                if isinstance(content, list):
                    for item in content:
                        if isinstance(item, dict) and item.get('type') == 'text':
                            text = item.get('text', '')
                            if text:
                                last_assistant = text[:max_chars]
                                if len(text) > max_chars:
                                    last_assistant += '...'
                                break
                elif isinstance(content, str):
                    last_assistant = content[:max_chars]
                    if len(content) > max_chars:
                        last_assistant += '...'
            
            elif role == 'user' and not last_user:
                content = entry.get('content', [])
                if isinstance(content, list):
                    for item in content:
                        if isinstance(item, dict) and item.get('type') == 'text':
                            text = item.get('text', '')
                            if text:
                                last_user = text[:max_chars]
                                if len(text) > max_chars:
                                    last_user += '...'
                                break
                elif isinstance(content, str):
                    last_user = content[:max_chars]
                    if len(content) > max_chars:
                        last_user += '...'
            
            if last_user and last_assistant:
                break
        except:
            continue
    
    # 输出摘要
    summary = ''
    if last_user:
        summary = '问: ' + last_user.replace('\\n', ' ').strip()
    if last_assistant:
        if summary:
            summary += ' | '
        summary += '答: ' + last_assistant.replace('\\n', ' ').strip()
    
    if summary:
        print(summary[:200])  # 限制总长度
except Exception as e:
    pass
" 2>/dev/null
    fi
}

# 检测运行环境
detect_environment() {
    local env_parts=()

    # 1. 检测客户端类型：Cursor / VS Code / 终端
    if [ -n "$CURSOR_AGENT" ]; then
        env_parts+=("Cursor")
    elif [ -n "$VSCODE_PID" ] || [ -n "$VSCODE_IPC_HOOK_CLI" ]; then
        env_parts+=("VSCode")
    else
        # 终端环境
        case "$TERM_PROGRAM" in
            iTerm.app)    env_parts+=("iTerm2") ;;
            Apple_Terminal) env_parts+=("Terminal") ;;
            WezTerm)      env_parts+=("WezTerm") ;;
            alacritty)    env_parts+=("Alacritty") ;;
            *)
                if [ -n "$WT_SESSION" ]; then
                    env_parts+=("WinTerm")
                elif [ -n "$TERM_PROGRAM" ]; then
                    env_parts+=("$TERM_PROGRAM")
                else
                    env_parts+=("CLI")
                fi
                ;;
        esac
    fi

    # 2. 检测是否在 tmux 中
    if [ -n "$TMUX" ]; then
        # 尝试获取 tmux session 名称
        local tmux_session=""
        if command -v tmux >/dev/null 2>&1; then
            tmux_session=$(tmux display-message -p '#S' 2>/dev/null)
        fi
        if [ -n "$tmux_session" ]; then
            env_parts+=("tmux:$tmux_session")
        else
            env_parts+=("tmux")
        fi
    fi

    # 用 / 连接各部分
    local IFS="/"
    echo "${env_parts[*]}"
}

# 获取上下文信息
HOOK_MESSAGE=""
CONTEXT_INFO=""
PROJECT_NAME=""
ENV_NAME=$(detect_environment)

if [ -n "$INPUT_JSON" ]; then
    # 尝试获取 hook 提供的 message 字段（Notification hook）
    HOOK_MESSAGE=$(get_json_field "message" "$INPUT_JSON")
    
    # 获取事件名称
    HOOK_EVENT=$(get_json_field "hook_event_name" "$INPUT_JSON")
    
    # 提取项目名称（从 cwd 获取）
    CWD=$(get_json_field "cwd" "$INPUT_JSON")
    if [ -n "$CWD" ]; then
        PROJECT_NAME=$(basename "$CWD")
    fi
    
    # 对于 Stop hook，尝试从 transcript 获取最后的对话
    if [ "$HOOK_EVENT" = "Stop" ] || [ "$HOOK_EVENT" = "PostToolUse" ] || [ "$HOOK_EVENT" = "PostToolUseFailure" ]; then
        TRANSCRIPT_PATH=$(get_json_field "transcript_path" "$INPUT_JSON")
        if [ -n "$TRANSCRIPT_PATH" ]; then
            # 展开 ~
            TRANSCRIPT_PATH="${TRANSCRIPT_PATH/#\~/$HOME}"
            CONTEXT_INFO=$(get_last_exchange "$TRANSCRIPT_PATH" 80)
        fi
    fi
    
    # 对于 PostToolUse，获取工具名称
    if [ "$HOOK_EVENT" = "PostToolUse" ] || [ "$HOOK_EVENT" = "PostToolUseFailure" ]; then
        TOOL_NAME=$(get_json_field "tool_name" "$INPUT_JSON")
        if [ -n "$TOOL_NAME" ]; then
            CONTEXT_INFO="工具: $TOOL_NAME${CONTEXT_INFO:+ | $CONTEXT_INFO}"
        fi
    fi
    
    # 对于 PermissionRequest，从 tool_name + tool_input 构建消息
    if [ "$HOOK_EVENT" = "PermissionRequest" ] && [ -n "$INPUT_JSON" ]; then
        TMP_JSON=$(mktemp)
        printf '%s' "$INPUT_JSON" > "$TMP_JSON"
        PERM_MSG=$(python3 - "$TMP_JSON" <<'PY' 2>/dev/null
import sys, json
try:
    with open(sys.argv[1], 'r', encoding='utf-8') as f:
        d = json.load(f)
    tool = d.get('tool_name', '')
    inp = d.get('tool_input', {}) or {}
    if tool == 'Bash':
        cmd = inp.get('command', '')
        desc = inp.get('description', '')
        msg = f'需要确认 Bash: {cmd}' if cmd else '需要确认 Bash 命令'
        if desc:
            msg = f'{msg} ({desc})'
    elif tool:
        msg = f'需要确认 {tool}'
        if isinstance(inp, dict):
            if 'file_path' in inp:
                msg += f': {inp["file_path"]}'
            elif 'command' in inp:
                msg += f': {str(inp["command"])[:80]}'
    else:
        msg = ''
    print(msg[:150])
except:
    pass
PY
)
        rm -f "$TMP_JSON"
        if [ -n "$PERM_MSG" ]; then
            HOOK_MESSAGE="$PERM_MSG"
        fi
    fi
fi

# 通知配置
case "$NOTIFICATION_TYPE" in
    confirmation)
        SOUND_FILE="$SOUNDS_DIR/confirmation.wav"
        # 优先使用 hook 提供的 message（Notification 或 PermissionRequest）
        if [ -n "$HOOK_MESSAGE" ]; then
            MESSAGE="$HOOK_MESSAGE"
        else
            MESSAGE="需要您的确认"
        fi
        ;;
    taskCompleted)
        SOUND_FILE="$SOUNDS_DIR/success.wav"
        if [ -n "$CONTEXT_INFO" ]; then
            MESSAGE="✓ 完成 | $CONTEXT_INFO"
        else
            MESSAGE="任务已完成"
        fi
        ;;
    taskFailed)
        SOUND_FILE="$SOUNDS_DIR/failure.wav"
        if [ -n "$CONTEXT_INFO" ]; then
            MESSAGE="✗ 失败 | $CONTEXT_INFO"
        else
            MESSAGE="任务失败"
        fi
        ;;
    *)
        echo "Unknown notification type: $NOTIFICATION_TYPE" >&2
        exit 1
        ;;
esac

# 在消息前添加来源标识：[环境/项目]
SOURCE_TAG=""
if [ -n "$ENV_NAME" ] && [ -n "$PROJECT_NAME" ]; then
    SOURCE_TAG="[$ENV_NAME $PROJECT_NAME]"
elif [ -n "$ENV_NAME" ]; then
    SOURCE_TAG="[$ENV_NAME]"
elif [ -n "$PROJECT_NAME" ]; then
    SOURCE_TAG="[$PROJECT_NAME]"
fi
if [ -n "$SOURCE_TAG" ]; then
    MESSAGE="$SOURCE_TAG $MESSAGE"
fi

VOLUME="0.7"

# 播放声音
if [ -f "$SOUND_FILE" ]; then
    "$SCRIPTS_DIR/play-sound.sh" "$SOUND_FILE" "$VOLUME"
fi

# 发送系统通知
"$SCRIPTS_DIR/system-notify.sh" "$MESSAGE"

exit 0
