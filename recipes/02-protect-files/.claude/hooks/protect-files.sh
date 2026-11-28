#!/usr/bin/env bash
# PreToolUse hook: refuse Edit and Write on paths listed in
# .claude/protected-paths. Patterns are shell globs, one per line.
# A pattern without a slash also matches the file name in any directory.

input=$(cat)
file=$(jq -r '.tool_input | .file_path // .notebook_path // empty' \
  <<<"$input")
[ -n "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$PWD}"
list="$root/.claude/protected-paths"
[ -f "$list" ] || exit 0

rel="${file#"$root"/}"
name="${file##*/}"

# True when text $1 matches glob $2.
matches() {
  # shellcheck disable=SC2053  # the right side is meant to be a glob
  [[ "$1" == $2 ]]
}

while IFS= read -r pattern || [ -n "$pattern" ]; do
  case "$pattern" in '' | '#'*) continue ;; esac
  if matches "$rel" "$pattern" ||
    { [[ "$pattern" != */* ]] && matches "$name" "$pattern"; }; then
    why="$rel is protected"
    why="$why (rule: $pattern in .claude/protected-paths)."
    why="$why Do not change it by any other means."
    why="$why Tell the user what change is needed and let them make it."
    jq -n --arg why "$why" '{
      hookSpecificOutput: {
        hookEventName: "PreToolUse",
        permissionDecision: "deny",
        permissionDecisionReason: $why
      }
    }'
    exit 0
  fi
done <"$list"
exit 0
