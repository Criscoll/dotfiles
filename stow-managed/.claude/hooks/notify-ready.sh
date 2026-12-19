#!/bin/sh

HOOK_LOGGER="$HOME/.claude/hooks/hook-logger.sh"
if [ -r "$HOOK_LOGGER" ]; then
    . "$HOOK_LOGGER" 2>/dev/null || true
fi
if ! command -v hook_log_start >/dev/null 2>&1; then
    hook_log_start() { :; }
    hook_log_end()   { :; }
fi

if [ "$1" = "antigravity" ]; then
    HARNESS="antigravity"
    EVENT="Stop"
    TITLE="Antigravity"
else
    HARNESS="claude-code"
    EVENT="Notification"
    TITLE="Claude Code"
fi

hook_log_start "notify-ready" "$EVENT" "$HARNESS"

notify_core="$HOME/.claude/hooks/notify-core.sh"
if [ -r "$notify_core" ]; then
    sh "$notify_core" "$TITLE"
fi

hook_log_end "notified" "" 0
[ "$HARNESS" = "antigravity" ] && printf '{"decision":"stop"}\n'
exit 0
