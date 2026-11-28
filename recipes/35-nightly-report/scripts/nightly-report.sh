#!/usr/bin/env bash
# Writes a short maintenance report for the last day of work:
# reports/YYYY-MM-DD.md. A script collects the facts, and Claude
# Code reads the changes and says what needs attention.
# Usage: scripts/nightly-report.sh [since]     default: "24 hours ago"
set -u
since=${1:-24 hours ago}
MODEL="${REPORT_MODEL:-haiku}"
TEST_CMD="${REPORT_TEST_CMD:-node --test}"
out="reports/$(date +%Y-%m-%d).md"
mkdir -p reports

commits=$(git log --since="$since" --no-merges --format='%h %an: %s')
count=$(grep -c . <<<"$commits")
if $TEST_CMD >/dev/null 2>&1; then tests="pass"; else tests="FAIL"; fi
todos=$(git grep -nE 'TODO|FIXME|HACK' -- . ':!reports' ':!scripts' \
  2>/dev/null | head -n 40)
untested=$(for f in src/*.js; do
  [ -e "test/$(basename "$f" .js).test.js" ] || echo "$f"
done)

facts="Commits since $since: $count
$commits

Tests ($TEST_CMD): $tests

Source files without a test file:
${untested:-none}

TODO, FIXME and HACK markers:
${todos:-none}"

if [ "$count" -eq 0 ] && [ "$tests" = "pass" ]; then
  printf '# Report %s\n\nNo commits since %s. Tests pass.\n' \
    "$(date +%Y-%m-%d)" "$since" > "$out"
  echo "Wrote $out (quiet day, Claude was not called)"; exit 0
fi

answer=$(claude -p "Write the daily maintenance report for this
repository. The facts are in the input. Read the commits with
'git show' where you need the detail.

Use exactly these headings: '## What changed' (at most five bullet
points, for a teammate who was away), '## Needs attention' (risks
you can point to with a file and line; write 'Nothing.' if there are
none), '## Numbers' (the facts as a short list).
Your whole answer is the report: no text before the first heading
and none after the last list. Do not change any file." \
  --model "$MODEL" --output-format json \
  --tools "Read,Grep,Glob,Bash" \
  --allowedTools "Read,Grep,Glob,Bash(git show *),Bash(git log *)" \
  --permission-mode dontAsk \
  --max-turns 15 --max-budget-usd "${REPORT_MAX_USD:-0.30}" \
  <<<"$facts")

failed=$(jq -r '.is_error' <<<"$answer" 2>/dev/null)
if [ "$failed" != "false" ]; then
  printf '# Report %s\n\nClaude did not finish (%s).\n\n' \
    "$(date +%Y-%m-%d)" \
    "$(jq -r '.subtype // "no answer"' <<<"$answer" 2>/dev/null)" \
    > "$out"
  printf '```\n%s\n```\n' "$facts" >> "$out"
  echo "Wrote $out (facts only)"; exit 1
fi
{
  echo "# Report $(date +%Y-%m-%d)"; echo
  jq -r '.result' <<<"$answer"
} > "$out"
cents=$(jq -r '.total_cost_usd * 10000 | round / 100' <<<"$answer")
echo "Wrote $out ($cents cents)"
