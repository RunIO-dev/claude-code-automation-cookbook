#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cp -r "$here/.claude" "$work/"
cd "$work"
export CLAUDE_PROJECT_DIR="$work"
hook=.claude/hooks/session-context.sh

# Outside a git repository: only the notes are printed.
out=$(echo '{"source":"startup"}' | bash $hook)
grep -q 'payments module is frozen' <<<"$out" || fail "notes missing"
grep -q 'Repository state' <<<"$out" && fail "git section without git"

git init -q -b feature/login .
git -c user.name=t -c user.email=t@example.com \
  commit -q --allow-empty -m "Add login form"
echo x > new.txt
out=$(echo '{"source":"startup"}' | bash $hook)
grep -q 'Branch: feature/login' <<<"$out" || fail "branch missing"
grep -q 'Add login form' <<<"$out" || fail "commit missing"
grep -q 'new.txt' <<<"$out" || fail "uncommitted file missing"
[ "${#out}" -lt 10000 ] || fail "output over the 10,000 character cap"

rm .claude/session-notes.md
out=$(echo '{}' | bash $hook)
grep -q 'Notes from the team' <<<"$out" && fail "notes without file"
echo "PASS 05-session-start-context"
