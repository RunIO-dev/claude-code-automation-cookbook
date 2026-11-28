#!/usr/bin/env bash
# PreToolUse hook: refuse Edit and Write on paths listed in
# .claude/protected-paths. Patterns are shell globs, one per line.
# A pattern without a slash also matches the file name in any directory.

input=$(cat)
file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
[ -n "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$PWD}"
list="$root/.claude/protected-paths"
[ -f "$list" ] || exit 0

rel="${file#"$root"/}"
name="${file##*/}"

while IFS= read -r pattern || [ -n "$pattern" ]; do
  case "$pattern" in '' | '#'*) continue ;; esac
  # shellcheck disable=SC2053  # the right side is meant to be a glob
  if [[ "$rel" == $pattern ]] || { [[ "$pattern" != */* ]] && [[ "$name" == $pattern ]]; }; then
    jq -n --arg f "$rel" --arg p "$pattern" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: ($f + " is protected (rule: " + $p + " in .claude/protected-paths). Do not change it by any other means. Tell the user what change is needed and let them make it.")
      }
    }'
    exit 0
  fi
done <"$list"
exit 0
