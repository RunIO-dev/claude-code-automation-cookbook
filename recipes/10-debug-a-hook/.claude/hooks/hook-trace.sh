#!/usr/bin/env bash
# Wraps another hook and records what it received and what it
# answered. Put it in front of the real command in settings.json:
#   "command": "\"$CLAUDE_PROJECT_DIR\"/.claude/hooks/hook-trace.sh
#               \"$CLAUDE_PROJECT_DIR\"/.claude/hooks/my-hook.sh"
# The trace goes to .claude/hook-trace.log.
log="${CLAUDE_PROJECT_DIR:-.}/.claude/hook-trace.log"
mkdir -p "$(dirname "$log")"
input=$(cat)
err=$(mktemp)
output=$(printf '%s' "$input" | "$@" 2>"$err")
code=$?
{
  echo "=== $(date +%H:%M:%S) $*"
  echo "event:  $(jq -r '.hook_event_name // "?"' <<<"$input")" \
       "tool: $(jq -r '.tool_name // "-"' <<<"$input")"
  echo "stdin:  $(jq -c . <<<"$input" 2>/dev/null | head -c 500)"
  echo "stdout: $output"
  echo "stderr: $(cat "$err")"
  echo "exit:   $code"
} >> "$log"
[ -z "$output" ] || printf '%s\n' "$output"
cat "$err" >&2
rm -f "$err"
exit "$code"
