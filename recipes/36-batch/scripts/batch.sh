#!/usr/bin/env bash
# Applies one prompt to many files, one Claude Code run per file,
# several at a time. Finished files are skipped on a second start.
# Usage: scripts/batch.sh <prompt-file> <file>...
#   e.g. scripts/batch.sh prompts/add-jsdoc.md src/*.js
set -u
prompt_file=${1:?usage: batch.sh <prompt-file> <file>...}
shift
[ $# -gt 0 ] || { echo "no files given"; exit 2; }
export BATCH_MODEL="${BATCH_MODEL:-haiku}"
export BATCH_MAX_USD="${BATCH_MAX_USD:-0.10}"     # per file
export BATCH_TOOLS="${BATCH_TOOLS:-Read,Edit}"
JOBS="${BATCH_JOBS:-3}"
BATCH_PROMPT=$(cat "$prompt_file") || exit 2
export BATCH_PROMPT
# One state folder per prompt, so a changed prompt starts again.
state=".batch/$(cksum <<<"$BATCH_PROMPT" | cut -d' ' -f1)"
export BATCH_STATE="$state"
mkdir -p "$state"

one_file() {
  local file=$1
  local result="$BATCH_STATE/$(tr '/' '_' <<<"$file").json"
  if [ -s "$result" ] &&
     [ "$(jq -r '.is_error' "$result" 2>/dev/null)" = "false" ]; then
    echo "skip  $file"; return 0
  fi
  claude -p "$BATCH_PROMPT

The file to work on is: $file
Work on this file only." \
    --model "$BATCH_MODEL" --output-format json \
    --permission-mode acceptEdits \
    --tools "$BATCH_TOOLS" --allowedTools "$BATCH_TOOLS" \
    --max-turns 12 --max-budget-usd "$BATCH_MAX_USD" \
    </dev/null >"$result" 2>/dev/null
  if [ "$(jq -r '.is_error' "$result" 2>/dev/null)" = "false" ]; then
    echo "done  $file"
  else
    echo "FAIL  $file ($(jq -r '.subtype // "no answer"' "$result" \
      2>/dev/null))"
  fi
}
export -f one_file

printf '%s\0' "$@" | xargs -0 -n 1 -P "$JOBS" bash -c 'one_file "$1"' _

echo
jq -rs '"\(map(select(.is_error == false)) | length) of \(length) " +
  "files done, \(map(.total_cost_usd // 0) | add * 10000 | round / 100)"
  + " cents in total"' "$state"/*.json
failed=$(jq -rs 'map(select(.is_error != false)) | length' \
  "$state"/*.json)
[ "$failed" -eq 0 ]
