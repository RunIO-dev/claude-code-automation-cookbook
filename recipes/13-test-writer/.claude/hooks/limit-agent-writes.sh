#!/usr/bin/env bash
# PreToolUse hook for Edit and Write: an agent listed in
# .claude/agent-write-rules may only write to the paths on its line.
# The main conversation and unlisted agents are not restricted.
input=$(cat)
agent=$(jq -r '.agent_type // empty' <<<"$input")
file=$(jq -r '.tool_input.file_path // empty' <<<"$input")
[ -n "$agent" ] && [ -n "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$PWD}"
rules="$root/.claude/agent-write-rules"
[ -f "$rules" ] || exit 0
allowed=$(awk -v a="$agent" '$1 == a { $1 = ""; print }' "$rules")
[ -n "$allowed" ] || exit 0

rel=${file#"$root"/}
case "$rel" in /*|../*|*/../*) rel="" ;; esac
if [ -n "$rel" ]; then
  set -f
  for pattern in $allowed; do
    # shellcheck disable=SC2254
    case "$rel" in
      ${pattern%/\*\*}/*) exit 0 ;;
      $pattern) exit 0 ;;
    esac
  done
fi

jq -n --arg a "$agent" --arg f "$file" --arg p "$allowed" '{
  hookSpecificOutput: {
    hookEventName: "PreToolUse",
    permissionDecision: "deny",
    permissionDecisionReason: ("The " + $a + " agent may only write to:"
      + $p + ". Do not change " + $f + ". Report what needs to"
      + " change there in your final answer.")
  }
}'
