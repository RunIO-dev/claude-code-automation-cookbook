#!/usr/bin/env bash
# Shared helper for the pipelines: runs one Claude Code stage, keeps
# a log of every stage, and stops the pipeline when a stage fails.
# Source this file. It needs jq.
#
#   stage <name> <prompt> [claude options...]
#   STAGE_INPUT=<file> stage <name> <prompt> [claude options...]
#
# A stage gets its input from the file in STAGE_INPUT. Do not pipe
# into a stage: a pipe runs it in a subshell, and its results are
# lost.
#
# Afterwards STAGE_RESULT holds the text answer and STAGE_DATA the
# structured output, when the stage was given a --json-schema.
# The pipeline keeps its files inside .git, so they are never
# committed and need no entry in .gitignore.
PIPELINE_DIR="${PIPELINE_DIR:-$(git rev-parse --git-dir)/pipeline}"
PIPELINE_LOG="$PIPELINE_DIR/log.tsv"
PIPELINE_MODEL="${PIPELINE_MODEL:-sonnet}"
mkdir -p "$PIPELINE_DIR"

say() { printf '\n== %s\n' "$*"; }

die() {
  printf '\nPIPELINE STOPPED: %s\n' "$*" >&2
  exit 1
}

stage() {
  local name=$1 prompt=$2 answer
  shift 2
  say "$name"
  answer=$(claude -p "$prompt" --model "$PIPELINE_MODEL" \
    --output-format json "$@" <"${STAGE_INPUT:-/dev/null}")
  STAGE_RESULT=$(jq -r '.result // empty' <<<"$answer" 2>/dev/null)
  STAGE_DATA=$(jq -c '.structured_output // empty' <<<"$answer" \
    2>/dev/null)
  printf '%s\t%s\t%s\t%s\n' "$name" \
    "$(jq -r '.total_cost_usd // 0' <<<"$answer" 2>/dev/null)" \
    "$(jq -r '.num_turns // 0' <<<"$answer" 2>/dev/null)" \
    "$(jq -r 'if .is_error then .subtype else "ok" end' \
       <<<"$answer" 2>/dev/null)" >> "$PIPELINE_LOG"
  if [ "$(jq -r '.is_error' <<<"$answer" 2>/dev/null)" != "false" ]
  then
    die "stage '$name' failed:" \
      "$(jq -r '.subtype // "no answer"' <<<"$answer" 2>/dev/null)"
  fi
}

pipeline_summary() {
  say "Stages"
  awk -F'\t' '{ printf "%-12s %6.2f cents  %2d turns  %s\n",
                  $1, $2 * 100, $3, $4; total += $2 }
       END { printf "%-12s %6.2f cents\n", "total", total * 100 }' \
    "$PIPELINE_LOG"
}
