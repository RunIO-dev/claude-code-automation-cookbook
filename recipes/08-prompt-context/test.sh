#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
hook="$PWD/.claude/hooks/prompt-context.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export CLAUDE_PROJECT_DIR="$work"
ctx() { echo '{"prompt":"hi"}' | bash "$hook" |
  jq -r '.hookSpecificOutput.additionalContext'; }

# Not a git repository: the hook stays silent.
[ -z "$(echo '{}' | bash "$hook")" ] || fail "output outside git"

git -C "$work" init -q -b feature/SHOP-482-coupon-codes
out=$(ctx)
grep -q 'Git branch: feature/SHOP-482-coupon-codes' <<<"$out" ||
  fail "branch missing: $out"
grep -q 'Ticket: SHOP-482\.' <<<"$out" || fail "ticket missing: $out"
grep -q "$(date +%Y-%m-%d)" <<<"$out" || fail "date missing"

git -C "$work" checkout -q -b main
out=$(ctx)
grep -q 'Git branch: main' <<<"$out" || fail "branch missing on main"
grep -q 'Ticket' <<<"$out" && fail "ticket invented on main"

git -C "$work" checkout -q -b fix/1234-typo
out=$(TICKET_PATTERN='[0-9]{3,}' ctx)
grep -q 'Ticket: 1234\.' <<<"$out" || fail "custom pattern failed"
echo "PASS 08-prompt-context"
