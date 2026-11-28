#!/usr/bin/env bash
# Reviews the changes between a base ref and HEAD with Claude Code
# and prints the review as Markdown.
# Usage: scripts/review-diff.sh <base-ref>      e.g. origin/main
# Exit code: 0 no blocking finding, 1 blocking finding, 2 no review.
set -u
base=${1:?usage: review-diff.sh <base-ref>}
MODEL="${REVIEW_MODEL:-sonnet}"
MAX_DIFF_LINES="${REVIEW_MAX_DIFF_LINES:-1500}"
here=$(cd "$(dirname "$0")" && pwd)

diff=$(git diff "$base"...HEAD) || exit 2
if [ -z "$diff" ]; then
  echo "No changes against $base."; exit 0
fi
lines=$(wc -l <<<"$diff")
if [ "$lines" -gt "$MAX_DIFF_LINES" ]; then
  echo "The diff has $lines lines, more than $MAX_DIFF_LINES." \
       "It is too large for an automatic review."
  exit 2
fi

answer=$(claude -p "$(cat "$here/review-prompt.md")" \
  --model "$MODEL" --output-format json \
  --json-schema "$(cat "$here/review-schema.json")" \
  --tools "Read,Grep,Glob" --allowedTools "Read,Grep,Glob" \
  --permission-mode dontAsk \
  --max-turns 25 --max-budget-usd "${REVIEW_MAX_USD:-1.00}" \
  <<<"$diff")

if [ "$(jq -r '.is_error' <<<"$answer" 2>/dev/null)" != "false" ] ||
   [ "$(jq -r '.structured_output // empty' <<<"$answer")" = "" ]; then
  echo "The review did not finish" \
    "($(jq -r '.subtype // "no answer"' <<<"$answer" 2>/dev/null))."
  exit 2
fi

jq -r '
  .structured_output as $r
  | "## Automated review\n",
    $r.summary, "",
    (if ($r.findings | length) == 0 then "No findings."
     else ($r.findings[]
       | "- **\(.severity)** `\(.file):\(.line)` \(.problem)"
         + "\n  Suggested change: \(.fix)") end),
    "",
    "_Model: \(.modelUsage | keys | join(", ")). " +
    "Cost: \(.total_cost_usd * 100 | . * 10 | round / 10) cents. " +
    "This review is advice. A person decides._"
' <<<"$answer"

blocking=$(jq '[.structured_output.findings[]
  | select(.severity == "critical")] | length' <<<"$answer")
[ "$blocking" -eq 0 ]
