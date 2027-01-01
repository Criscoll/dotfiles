#!/usr/bin/env bash
# PreToolUse hook — intercepts dangerous Bash commands and forces user confirmation.
# Invoked by Claude Code before every Bash tool call.
# Input: JSON on stdin with structure { "tool_input": { "command": "..." } }
#
# Fails open: if the command cannot be parsed, the hook exits 0 (allow through).

# Best-effort hook logging. Logger absence must never break the hook.
HOOK_LOGGER="$HOME/.claude/hooks/hook-logger.sh"
if [ -r "$HOOK_LOGGER" ]; then
    source "$HOOK_LOGGER" 2>/dev/null || true
fi
# Fallback no-ops if source failed or logger was absent
if ! declare -f hook_log_start >/dev/null 2>&1; then
    hook_log_start() { :; }
    hook_log_end()   { :; }
fi

input=$(cat)
ag_cmd=$(printf '%s' "$input" | jq -r '.toolCall.args.CommandLine // empty' 2>/dev/null)
if [ -n "$ag_cmd" ]; then
    HARNESS="antigravity"
    command="$ag_cmd"
else
    HARNESS="claude-code"
    command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
fi

hook_log_start "catch-dangerous-commands" "PreToolUse" "$HARNESS"

# If command is empty (or jq unavailable), allow through
[ -z "$command" ] && exit 0

# Patterns that require explicit user confirmation before running.
# Label / extended-regex pairs, matched line by line against the command.
dangerous_patterns=(
    # File deletion — rm as a command (standalone or after batch operators)
    'rm' '(^|&&|\|\||;|\|)[[:space:]]*(sudo[[:space:]]+)?rm[[:space:]]'
    # Git file removal
    'git rm' '(^|&&|\|\||;|\|)[[:space:]]*git[[:space:]]+rm[[:space:]]'
    # Hard reset — discards all uncommitted changes
    'git reset --hard' 'git[[:space:]]+reset[[:space:]]+--hard'
    # Force push — can overwrite remote history
    'git force push' 'git[[:space:]]+push[[:space:]].*(--force|-f)([[:space:]]|$)'
    # Git clean — permanently removes untracked files
    'git clean -f' 'git[[:space:]]+clean[[:space:]]+-[a-zA-Z]*f'
    # Discard working tree changes
    'git checkout/restore --' 'git[[:space:]]+(checkout|restore)[[:space:]]+--[[:space:]]'
    # find -delete / find -exec rm — mass file deletion that bypasses the rm pattern
    'find -delete' 'find[[:space:]].*-delete'
    'find -exec rm' 'find[[:space:]].*-exec[[:space:]]+(sudo[[:space:]]+)?rm'
    # Pipe to shell — executes arbitrary remote code
    'download piped to shell' '(curl|wget)[[:space:]].*\|[[:space:]]*(sudo[[:space:]]+)?(bash|sh|zsh)([[:space:]]|$)'
    # Downloading a binary/archive — fetching an installer or release archive
    'archive/binary download' '(curl|wget)[[:space:]].*\.(tar\.gz|tgz|tar\.xz|tar\.bz2|tar\.zst|zip|[Aa]pp[Ii]mage|deb|rpm)([[:space:]"?/]|$)'
    # Pipe a download straight into tar — extract-on-fetch binary install
    'download piped to tar' '(curl|wget)[[:space:]].*\|[[:space:]]*(sudo[[:space:]]+)?tar[[:space:]]'
    # Force-delete git branch — no recovery without reflog
    'git branch -D' 'git[[:space:]]+branch[[:space:]]+-D'
    # Git stash destruction — permanently loses stashed work
    'git stash drop/clear' 'git[[:space:]]+stash[[:space:]]+(drop|clear)'
    # History rewriting — destructive, often irreversible on remotes
    'git history rewrite' 'git[[:space:]]+(filter-branch|filter-repo)([[:space:]]|$)'
    # Truncate — zeros out file contents without removing the file
    'truncate' '(^|&&|\|\||;|\|)[[:space:]]*(sudo[[:space:]]+)?truncate[[:space:]]'
    # Shred — secure overwrite/delete, harder to recover than rm
    'shred' '(^|&&|\|\||;|\|)[[:space:]]*(sudo[[:space:]]+)?shred[[:space:]]'
    # Sudo — any privileged command execution
    'sudo' '(^|&&|\|\||;|\|)[[:space:]]*sudo[[:space:]]'
    # Kill — terminate processes
    'kill' '(^|&&|\|\||;|\|)[[:space:]]*(sudo[[:space:]]+)?kill(all)?[[:space:]]'
)

ask() {
    hook_log_end "asked" "$1" 0
    if [ "$HARNESS" = "antigravity" ]; then
        # agy ignores "ask" under toolPermission=always-proceed; force_ask always prompts.
        jq -n --arg reason "$1" '{"decision":"force_ask","reason":$reason}'
    else
        jq -n --arg reason "$1" \
            '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":$reason}}'
    fi
    exit 0
}

# True if every /tmp target in an rm segment really lives below /tmp.
# The parent is resolved so a symlink inside /tmp can't lead the rm elsewhere;
# a parent that doesn't exist yet can't be checked, so it counts as unsafe.
tmp_targets_safe() {
    local word parent tmp_real
    tmp_real=$(cd -P /tmp 2>/dev/null && pwd -P) || return 1
    for word in $1; do
        case "$word" in /tmp/*) ;; *) continue ;; esac
        case "$word/" in *//*/|*/./*|*/../*) return 1 ;; esac
        [ "$word" = "/tmp/" ] && return 1
        parent=$(cd -P "${word%/*}" 2>/dev/null && pwd -P) || return 1
        case "$parent/" in "$tmp_real"/*) ;; *) return 1 ;; esac
    done
    return 0
}

# Replace each harmless "rm [flags] /tmp/<plain path>..." segment with ":" so the
# patterns below only see the rest. Quotes, variables, globs and any non-/tmp
# target leave the segment as is, so it still prompts.
strip_benign_rm() {
    local split_re='^([^;|&]*)(&&|\|\||;|\||&)?(.*)$'
    local rm_re='^[[:space:]]*rm([[:space:]]+-[A-Za-z-]+)*([[:space:]]+/tmp/[A-Za-z0-9._/@%+=:,-]+)+([[:space:]]+2>/dev/null)?[[:space:]]*$'
    local line rest seg op out
    while IFS= read -r line || [ -n "$line" ]; do
        rest="$line" out=""
        while [ -n "$rest" ] && [[ $rest =~ $split_re ]]; do
            seg="${BASH_REMATCH[1]}" op="${BASH_REMATCH[2]}" rest="${BASH_REMATCH[3]}"
            if [ "$op" != "&" ] && [[ $seg =~ $rm_re ]] && tmp_targets_safe "$seg"; then
                seg=":"
            fi
            out="$out$seg$op"
        done
        printf '%s\n' "$out$rest"
    done <<< "$1"
}

checked="$command"
case "$command" in *rm*/tmp/*) checked=$(strip_benign_rm "$command") ;; esac

# Blank out forms that change nothing, so the patterns don't flag them: kill -0
# (is it alive?), kill -l/-L (list signals) and git clean dry runs. Only those
# words are replaced; the rest of the command is still checked.
checked=$(printf '%s' "$checked" | sed -E \
    -e ':again' -e 's/(^|&&|\|\||;|\|)([[:space:]]*)kill(all)?[[:space:]]+-(0|l|L)([[:space:];|&]|$)/\1\2:\5/g' \
    -e 't again' \
    -e 's/git[[:space:]]+clean[[:space:]]+-[dfiqxX]*n[dfinqxX]*([[:space:];|&]|$)/:\1/g')

# Name each rule that matched and the part of the command that tripped it. The
# harness already shows the full command, so the reason doesn't repeat it.
flagged=""
for ((i = 0; i < ${#dangerous_patterns[@]}; i += 2)); do
    label="${dangerous_patterns[i]}" pattern="${dangerous_patterns[i + 1]}"
    hits=$(printf '%s' "$checked" | command grep -noE "($pattern)[^;|&]*" | head -n 3)
    [ -z "$hits" ] && continue
    while IFS=: read -r line_number snippet; do
        snippet=$(printf '%s' "$snippet" | sed -E 's/^[;&|[:space:]]+//; s/([[:space:]]+[0-9]?>)?[[:space:]]*$//')
        [ "${#snippet}" -gt 100 ] && snippet="${snippet:0:100}..."
        flagged+=$'\n'"[$label] line $line_number: $snippet"
    done <<< "$hits"
done
[ -n "$flagged" ] && ask "Dangerous command detected, approval required. Flagged:$flagged"

hook_log_end "passed" "" 0
[ "$HARNESS" = "antigravity" ] && printf '{"decision":"allow"}\n'
exit 0
