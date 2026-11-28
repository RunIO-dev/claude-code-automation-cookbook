#!/usr/bin/env bash
# SessionStart hook: prints the state of the working tree and the
# team's notes. Claude Code adds whatever this prints to Claude's
# context before the first prompt.
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
MAX_NOTES_LINES=40

if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "## Repository state"
  echo "Branch: $(git branch --show-current 2>/dev/null)"
  echo "Last commits:"
  git log --oneline -5 2>/dev/null | sed 's/^/  /'
  changed=$(git status --short 2>/dev/null | head -20)
  if [ -n "$changed" ]; then
    echo "Uncommitted files:"
    echo "$changed" | sed 's/^/  /'
  else
    echo "Working tree is clean."
  fi
fi

notes=.claude/session-notes.md
if [ -f "$notes" ]; then
  echo
  echo "## Notes from the team ($notes)"
  head -n "$MAX_NOTES_LINES" "$notes"
fi
exit 0
