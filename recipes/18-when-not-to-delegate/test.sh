#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# A fake claude that answers with a fixed result and records its
# arguments, so the script is tested without a real session.
cat > "$work/claude" <<'FAKE'
#!/bin/sh
printf '%s\n' "$*" >> "$(dirname "$0")/calls.log"
echo '{"duration_ms":4200,"total_cost_usd":0.0123,"num_turns":3,
 "modelUsage":{"m":{"outputTokens":250},"n":{"outputTokens":50}}}'
FAKE
chmod +x "$work/claude"
out=$(PATH="$work:$PATH" bash measure.sh "What does subtotal do?")
[ "$(wc -l <<<"$out")" -eq 3 ] || fail "expected 3 lines: $out"
grep -q "^direct	4.2	1.23	3	300$" <<<"$out" || fail "direct row: $out"
grep -q "^delegated	4.2	1.23	3	300$" <<<"$out" || fail "delegated row"
sed -n 1p "$work/calls.log" | grep -q -- '--disallowedTools Agent' ||
  fail "direct run must disable the Agent tool"
sed -n 2p "$work/calls.log" | grep -q 'subagent' ||
  fail "delegated run must ask for a subagent"
node --test >/dev/null 2>&1 || fail "demo project tests fail"
echo "PASS 18-when-not-to-delegate"
