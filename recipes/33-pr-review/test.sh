#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
jq empty "$here/scripts/review-schema.json" || fail "schema invalid"
grep -q 'scripts/review-diff.sh' "$here/ci/pr-review.yml" ||
  fail "workflow does not call the script"
grep -q 'pull-requests: write' "$here/ci/pr-review.yml" ||
  fail "workflow permissions"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -r "$here/src" "$here/scripts" "$work/"
cd "$work"
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
g init -q -b main . && g add -A && g commit -q -m "Start"
g checkout -q -b feature
echo "// change" >> src/cart.js
g commit -q -am "Change cart"

mkdir bin
cat > bin/claude <<'FAKE'
#!/bin/sh
printf '%s\n' "$*" > "$(dirname "$0")/args.log"
cat > "$(dirname "$0")/stdin.log"
printf '%s\n' "$FAKE_ANSWER"
FAKE
chmod +x bin/claude
export PATH="$work/bin:$PATH"
finding() { printf '{"severity":"%s","file":"src/cart.js","line":3,
  "problem":"P","fix":"F"}' "$1"; }
answer() { printf '{"is_error":false,"total_cost_usd":0.0412,
  "modelUsage":{"claude-sonnet":{}},"structured_output":{
  "summary":"Adds a comment.","findings":[%s]}}' "$1"; }

# No findings: exit 0.
export FAKE_ANSWER; FAKE_ANSWER=$(answer "")
out=$(bash scripts/review-diff.sh main) || fail "clean review exit"
grep -q '^No findings\.$' <<<"$out" || fail "no findings text: $out"
grep -q 'Cost: 4.1 cents' <<<"$out" || fail "cost: $out"
grep -q '^+// change' bin/stdin.log || fail "diff not sent on stdin"
grep -q -- '--permission-mode dontAsk' bin/args.log || fail "mode"
grep -q -- '--tools Read,Grep,Glob' bin/args.log || fail "tools"

# A major finding is reported and does not fail the job.
FAKE_ANSWER=$(answer "$(finding major)")
out=$(bash scripts/review-diff.sh main) || fail "major must not block"
grep -qF -- '- **major** `src/cart.js:3` P' <<<"$out" || fail "$out"

# A critical finding: exit 1.
FAKE_ANSWER=$(answer "$(finding critical)")
code=0; bash scripts/review-diff.sh main >/dev/null || code=$?
[ "$code" -eq 1 ] || fail "critical must exit 1, got $code"

# No usable answer: exit 2.
FAKE_ANSWER='{"is_error":true,"subtype":"error_max_budget_usd"}'
code=0; out=$(bash scripts/review-diff.sh main) || code=$?
[ "$code" -eq 2 ] || fail "failed review must exit 2"
grep -q 'error_max_budget_usd' <<<"$out" || fail "reason missing"

# A diff over the limit is not sent at all.
: > bin/args.log
code=0
out=$(REVIEW_MAX_DIFF_LINES=3 bash scripts/review-diff.sh main) ||
  code=$?
[ "$code" -eq 2 ] || fail "large diff must exit 2"
[ ! -s bin/args.log ] || fail "claude was called for a large diff"

# Nothing changed: exit 0 without calling Claude.
out=$(bash scripts/review-diff.sh feature)
grep -q 'No changes' <<<"$out" || fail "empty diff: $out"
echo "PASS 33-pr-review"
