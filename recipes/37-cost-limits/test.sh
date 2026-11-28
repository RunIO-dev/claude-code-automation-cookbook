#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
printf '%s\n' "$*" >> "$(dirname "$0")/args.log"
[ -n "${FAKE_SLEEP:-}" ] && sleep "$FAKE_SLEEP"
printf '%s\n' "$FAKE_ANSWER"
exit "${FAKE_EXIT:-0}"
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH" CLAUDE_LEDGER_DIR="$work/ledger"
export CLAUDE_DAILY_USD=1.00 CLAUDE_RUN_USD=0.60
b() { bash claude-budget.sh "$@"; }
ledger="$work/ledger/$(date +%Y-%m-%d).tsv"
last_cap() { tail -n 1 "$work/bin/args.log" |
  sed -n 's/.*--max-budget-usd \([0-9.]*\).*/\1/p'; }

out=$(b report); [ "$out" = "No runs on $(date +%Y-%m-%d)." ] ||
  fail "empty report: $out"

# First run: the per-run limit applies.
export FAKE_ANSWER='{"is_error":false,"result":"hello",
"total_cost_usd":0.55,"num_turns":4}'
out=$(b run review "Review this" --model haiku)
[ "$out" = "hello" ] || fail "result not printed: $out"
[ "$(last_cap)" = "0.60" ] || fail "per-run cap: $(last_cap)"
grep -q -- '--model haiku' "$work/bin/args.log" || fail "options lost"
[ "$(cut -f2,3,4,5 "$ledger")" = "review	0.55	ok	4" ] ||
  fail "ledger line: $(cat "$ledger")"

# Second run: only 0.45 is left of the day.
export FAKE_ANSWER='{"is_error":true,"subtype":"error_max_budget_usd",
"total_cost_usd":0.47,"num_turns":9}'
export FAKE_EXIT=1
code=0; b run nightly "Report" 2>"$work/err" || code=$?
[ "$code" -eq 1 ] || fail "exit code of claude not kept"
[ "$(last_cap)" = "0.4500" ] || fail "remaining cap: $(last_cap)"
grep -q 'error_max_budget_usd' "$work/err" || fail "limit not reported"

# The day's budget is spent: the third run is refused.
before=$(wc -l < "$work/bin/args.log")
code=0; b run review "Again" 2>"$work/err" || code=$?
[ "$code" -eq 75 ] || fail "spent budget must exit 75, got $code"
grep -q 'Budget spent: \$1.0200 of \$1.00' "$work/err" ||
  fail "message: $(cat "$work/err")"
[ "$(wc -l < "$work/bin/args.log")" -eq "$before" ] ||
  fail "claude was started although the budget is spent"

out=$(b report)
grep -Eq '^review +1 run\(s\)  \$0.5500$' <<<"$out" || fail "$out"
grep -Eq '^total +\$1.0200$' <<<"$out" || fail "total: $out"

# A run that hangs is stopped and still written to the ledger.
export CLAUDE_DAILY_USD=5 CLAUDE_RUN_SECONDS=1 FAKE_SLEEP=3 FAKE_EXIT=0
code=0; b run slow "Wait" 2>"$work/err" || code=$?
[ "$code" -eq 124 ] || fail "timeout must exit 124, got $code"
tail -n 1 "$ledger" | grep -q 'slow	0	killed' ||
  fail "killed run not in the ledger: $(tail -n 1 "$ledger")"
echo "PASS 37-cost-limits"
