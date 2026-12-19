#!/usr/bin/env bash
# PostToolUse hook for Antigravity — runs lint-file.sh on written/edited files.
# Input: JSON on stdin with structure { "toolCall": { "args": { "Path": "..." } } }
# Output: {} on stdout (linter output redirected to stderr so protojson stays valid).

HOOK_LOGGER="$HOME/.claude/hooks/hook-logger.sh"
if [ -r "$HOOK_LOGGER" ]; then
    source "$HOOK_LOGGER" 2>/dev/null || true
fi
if ! declare -f hook_log_start >/dev/null 2>&1; then
    hook_log_start() { :; }
    hook_log_end()   { :; }
fi

hook_log_start "lint-on-edit" "PostToolUse" "antigravity"

input=$(cat)
file=$(printf '%s' "$input" | jq -r '.toolCall.args.Path // empty' 2>/dev/null)

if [ -n "$file" ] && [ -x "$HOME/bin/agent_scripts/lint-file.sh" ]; then
    bash "$HOME/bin/agent_scripts/lint-file.sh" "$file" >&2 || true
fi

hook_log_end "passed" "" 0
printf '{}\n'
exit 0
