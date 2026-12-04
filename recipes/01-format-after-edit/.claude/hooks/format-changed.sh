#!/usr/bin/env bash
# Stop hook: format every file that changed during this session,
# by handing each one to the PostToolUse script.
cd "${CLAUDE_PROJECT_DIR:-$PWD}" || exit 0
dir=$(git rev-parse --git-dir 2>/dev/null) || exit 0
baseline="$dir/format-baseline"
git status --porcelain --untracked-files=all -z |
  while IFS= read -r -d '' entry; do
    file=${entry:3}
    # A rename or copy is followed by the old path as a second field.
    case ${entry:0:2} in *R* | *C*) IFS= read -r -d '' _ ;; esac
    [ -f "$file" ] || continue
    # Skip what was already changed when the session started.
    [ -f "$baseline" ] && grep -zqxF -- "$entry" "$baseline" && continue
    jq -n --arg f "$PWD/$file" '{tool_input: {file_path: $f}}' |
      .claude/hooks/format-file.sh >/dev/null
  done
exit 0
