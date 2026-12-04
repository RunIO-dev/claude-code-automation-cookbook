#!/usr/bin/env bash
# SessionStart hook: remember which files were already changed, so that
# the Stop hook leaves them alone. The list is kept inside .git, where
# it does not show up as a change itself.
cd "${CLAUDE_PROJECT_DIR:-$PWD}" || exit 0
dir=$(git rev-parse --git-dir 2>/dev/null) || exit 0
git status --porcelain --untracked-files=all -z >"$dir/format-baseline"
exit 0
