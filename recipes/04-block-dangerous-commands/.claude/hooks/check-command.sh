#!/usr/bin/env bash
# PreToolUse hook for Bash: deny commands that destroy work, and ask the
# user before commands that publish it. Rules live in .claude/command-rules:
#   deny|ask <TAB> extended regex <TAB> reason shown to Claude or the user
# This is a seat belt, not a sandbox: a regex cannot catch every spelling.

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
[ -n "$cmd" ] || exit 0

rules="${CLAUDE_PROJECT_DIR:-$PWD}/.claude/command-rules"
[ -f "$rules" ] || exit 0

verdict="" why=""
while IFS=$'\t' read -r action regex reason || [ -n "$action" ]; do
  case "$action" in deny | ask) ;; *) continue ;; esac
  if grep -Eiq -- "$regex" <<<"$cmd"; then
    # deny wins over ask; the first matching rule of each kind supplies the reason
    if [ "$action" = deny ]; then
      verdict=deny why=$reason
      break
    elif [ -z "$verdict" ]; then
      verdict=ask why=$reason
    fi
  fi
done <"$rules"

[ -n "$verdict" ] || exit 0
jq -n --arg d "$verdict" --arg r "$why" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: $d,
    permissionDecisionReason: $r
  }
}'
