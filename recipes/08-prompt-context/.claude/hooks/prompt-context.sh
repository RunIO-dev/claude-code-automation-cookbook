#!/usr/bin/env bash
# UserPromptSubmit hook: adds the branch, the ticket found in the
# branch name, and today's date to every prompt.
# TICKET_PATTERN is an extended regular expression for your tracker.
TICKET_PATTERN="${TICKET_PATTERN:-[A-Z][A-Z0-9]+-[0-9]+}"
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

branch=$(git branch --show-current 2>/dev/null)
[ -n "$branch" ] || exit 0
ticket=$(grep -oE "$TICKET_PATTERN" <<<"$branch" | head -n 1)

context="Git branch: $branch. Today is $(date +%Y-%m-%d)."
if [ -n "$ticket" ]; then
  context="$context Ticket: $ticket."
  context="$context Use it as the prefix of commit messages."
fi

jq -n --arg c "$context" '{
  hookSpecificOutput: {
    hookEventName: "UserPromptSubmit",
    additionalContext: $c
  }
}'
