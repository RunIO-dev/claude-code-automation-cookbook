#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# A fake claude that records its arguments and its stdin, and
# answers with the JSON in $FAKE_ANSWER and the exit code $FAKE_EXIT.
cat > "$work/claude" <<'FAKE'
#!/bin/sh
printf '%s\n' "$*" > "$(dirname "$0")/args.log"
cat > "$(dirname "$0")/stdin.log"
printf '%s\n' "$FAKE_ANSWER"
exit "${FAKE_EXIT:-0}"
FAKE
chmod +x "$work/claude"
export PATH="$work:$PATH"

# A passing command: Claude is not called at all.
out=$(bash explain-failure.sh true)
[ "$out" = "OK: true" ] || fail "passing command: $out"
[ ! -e "$work/args.log" ] || fail "claude called for a passing command"

# A failing command with a good answer.
export FAKE_ANSWER='{"is_error":false,"total_cost_usd":0.0031,
"num_turns":3,"structured_output":{"cause":"x is undefined",
"file":"src/a.js","line":7,"fix":"declare x","confidence":"high"}}'
code=0
out=$(bash explain-failure.sh sh -c 'echo "boom at a.js:7"; exit 3') ||
  code=$?
[ "$code" -eq 3 ] || fail "exit code of the command not kept ($code)"
grep -q '^Cause:      x is undefined$' <<<"$out" || fail "cause: $out"
grep -q '^Where:      src/a.js:7$' <<<"$out" || fail "where"
grep -q '(0.31 cents, 3 turns)' <<<"$out" || fail "cost line: $out"
grep -q 'boom at a.js:7' "$work/stdin.log" || fail "log not piped"
grep -q -- '--tools Read,Grep,Glob' "$work/args.log" ||
  fail "tools not restricted"
grep -q -- '--max-turns 8 --max-budget-usd 0.25' "$work/args.log" ||
  fail "limits missing"

# Claude hits a limit: the script falls back to the raw log.
export FAKE_ANSWER='{"is_error":true,"subtype":"error_max_turns"}'
export FAKE_EXIT=1
code=0
out=$(bash explain-failure.sh sh -c 'echo "raw error text"; exit 2') ||
  code=$?
[ "$code" -eq 2 ] || fail "exit code after a failed diagnosis"
grep -q 'No diagnosis (error_max_turns)' <<<"$out" || fail "fallback: $out"
grep -q 'raw error text' <<<"$out" || fail "raw log not shown"

# Claude prints nothing at all.
export FAKE_ANSWER='' FAKE_EXIT=1
out=$(bash explain-failure.sh sh -c 'echo "raw"; exit 2') || true
grep -q 'No diagnosis' <<<"$out" || fail "empty answer: $out"
echo "PASS 32-headless-script"
