#!/usr/bin/env bash
# Runs a command. When it fails, asks Claude Code for the cause and
# prints a short diagnosis. The exit code of the command is kept.
# Usage: ./explain-failure.sh <command> [arguments...]
#   e.g. ./explain-failure.sh node --test
set -u
MODEL="${EXPLAIN_MODEL:-haiku}"
SCHEMA='{
  "type": "object",
  "properties": {
    "cause": {"type": "string"},
    "file": {"type": "string"},
    "line": {"type": "integer"},
    "fix": {"type": "string"},
    "confidence": {"type": "string", "enum": ["high", "medium", "low"]}
  },
  "required": ["cause", "fix", "confidence"]
}'

log=$(mktemp)
"$@" >"$log" 2>&1
status=$?
if [ "$status" -eq 0 ]; then
  echo "OK: $*"
  exit 0
fi

echo "FAILED ($status): $*"
# The last 200 lines hold the error. Claude may read files but
# cannot change anything or run commands.
answer=$(tail -n 200 "$log" | claude -p \
  "This is the output of the failed command '$*'. Find the cause.
Read the files that the output names before you answer." \
  --model "$MODEL" --output-format json --json-schema "$SCHEMA" \
  --tools "Read,Grep,Glob" --allowedTools "Read,Grep,Glob" \
  --max-turns 8 --max-budget-usd 0.25)
claude_status=$?

if [ "$claude_status" -ne 0 ] ||
   [ "$(jq -r '.is_error' <<<"$answer" 2>/dev/null)" != "false" ] ||
   [ "$(jq -r '.structured_output // empty' <<<"$answer")" = "" ]; then
  reason=$(jq -r '.subtype // "no answer"' <<<"$answer" 2>/dev/null)
  echo "No diagnosis (${reason:-no answer}). Last lines of the log:"
  tail -n 15 "$log"
else
  jq -r '.structured_output |
    "Cause:      \(.cause)",
    "Where:      \(.file // "?"):\(.line // "?")",
    "Fix:        \(.fix)",
    "Confidence: \(.confidence)"' <<<"$answer"
  jq -r '"(\(.total_cost_usd * 100 | . * 100 | round / 100) cents, " +
    "\(.num_turns) turns)"' <<<"$answer"
fi
unlink "$log"
exit "$status"
