#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
grep -q 'scripts/nightly-report.sh' "$here/ci/nightly.yml" ||
  fail "workflow does not call the script"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/test" "$here/scripts" "$here/package.json" \
  "$work/repo/"
cd "$work/repo"
g() { git -c user.name=Dana -c user.email=t@example.com "$@"; }
g init -q -b main .
g add -A
GIT_COMMITTER_DATE="2020-01-01T00:00:00" \
  g commit -q -m "Start" --date "2020-01-01T00:00:00"

cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
printf '%s\n' "$*" > "$(dirname "$0")/args.log"
cat > "$(dirname "$0")/stdin.log"
printf '%s\n' "$FAKE_ANSWER"
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH"
today="reports/$(date +%Y-%m-%d).md"

# A quiet day: no commits, tests pass, Claude is not called.
out=$(bash scripts/nightly-report.sh)
grep -q 'quiet day' <<<"$out" || fail "quiet day: $out"
grep -q 'No commits since' "$today" || fail "quiet report"
[ ! -e "$work/bin/args.log" ] || fail "claude called on a quiet day"

# A day with a commit.
echo "// TODO: validate the percentage" >> src/coupon.js
g commit -q -am "Add coupon note"
export FAKE_ANSWER='{"is_error":false,"total_cost_usd":0.0123,
"result":"## What changed\n- One note.\n\n## Needs attention\nNothing."}'
out=$(bash scripts/nightly-report.sh)
grep -q '1.23 cents' <<<"$out" || fail "cost: $out"
grep -q '^## What changed$' "$today" || fail "report body"
grep -q 'Commits since 24 hours ago: 1' "$work/bin/stdin.log" ||
  fail "commit count not in the facts"
grep -q 'Dana: Add coupon note' "$work/bin/stdin.log" || fail "commit"
grep -q 'TODO: validate the percentage' "$work/bin/stdin.log" ||
  fail "TODO marker not in the facts"
grep -q 'src/coupon.js' "$work/bin/stdin.log" || fail "untested files"
grep -q -- '--permission-mode dontAsk' "$work/bin/args.log" ||
  fail "permission mode"

# Claude fails: the facts are still written.
export FAKE_ANSWER='{"is_error":true,"subtype":"error_max_turns"}'
code=0; bash scripts/nightly-report.sh >/dev/null || code=$?
[ "$code" -eq 1 ] || fail "failed run must exit 1"
grep -q 'Claude did not finish (error_max_turns)' "$today" ||
  fail "fallback report"
grep -q 'Dana: Add coupon note' "$today" || fail "facts in fallback"
echo "PASS 35-nightly-report"
