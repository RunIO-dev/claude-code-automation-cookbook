#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
f=.claude/settings.json
jq empty $f || fail "settings.json is not valid JSON"
has() { jq -e --arg r "$2" ".permissions.$1 | index(\$r)" $f >/dev/null; }
has allow 'Bash(gh issue view *)' || fail "reading issues not allowed"
has ask 'Bash(gh pr create *)' || fail "pr create must ask"
has ask 'Bash(gh api *)' || fail "gh api must ask"
has deny 'Bash(gh secret *)' || fail "secrets must be denied"
has deny 'Bash(gh auth *)' || fail "auth must be denied"
# No rule may appear in two lists, and every rule is a gh command.
[ -z "$(jq -r '.permissions[] | .[]' $f | sort | uniq -d)" ] ||
  fail "a rule appears twice"
jq -r '.permissions[] | .[]' $f | grep -vq '^Bash(gh [a-z-]* ' &&
  fail "unexpected rule shape"
# Nothing that writes may be in the allow list.
jq -r '.permissions.allow[]' $f |
  grep -Eq 'create|comment|merge|close|delete|edit|api' &&
  fail "a writing command is in the allow list"
echo "PASS 27-github-access"
