#!/usr/bin/env bash
# Runs "claude -p" under a daily budget. Every run is written to a
# ledger, and a run is refused when the day's budget is spent.
#
#   claude-budget.sh run <label> <prompt> [claude options...]
#   claude-budget.sh report [YYYY-MM-DD]
#
# CLAUDE_DAILY_USD   budget for one day, default 2.00
# CLAUDE_RUN_USD     most that one run may spend, default 0.50
# CLAUDE_RUN_TURNS   most turns for one run, default 25
# CLAUDE_RUN_SECONDS wall-clock limit for one run, default 600
# CLAUDE_LEDGER_DIR  where the ledger is kept, default ~/.claude-spend
# Exit code: that of claude, or 75 when the budget is spent.
set -u
DAILY="${CLAUDE_DAILY_USD:-2.00}"
PER_RUN="${CLAUDE_RUN_USD:-0.50}"
TURNS="${CLAUDE_RUN_TURNS:-25}"
SECONDS_MAX="${CLAUDE_RUN_SECONDS:-600}"
dir="${CLAUDE_LEDGER_DIR:-$HOME/.claude-spend}"
mkdir -p "$dir"
spent_on() { # prints the sum of the cost column of one day's ledger
  awk -F'\t' '{ s += $3 } END { printf "%.4f", s }' \
    "$dir/$1.tsv" 2>/dev/null || echo 0.0000
}
less_than() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a < b) }'; }

case "${1:-}" in
report)
  day=${2:-$(date +%Y-%m-%d)}
  [ -f "$dir/$day.tsv" ] || { echo "No runs on $day."; exit 0; }
  awk -F'\t' '{ cost[$2] += $3; runs[$2]++; total += $3 }
    END { for (l in cost)
            printf "%-20s %3d run(s)  $%.4f\n", l, runs[l], cost[l]
          printf "%-20s             $%.4f\n", "total", total }' \
    "$dir/$day.tsv" | sort
  ;;
run)
  label=${2:?label missing}; prompt=${3:?prompt missing}; shift 3
  today=$(date +%Y-%m-%d)
  spent=$(spent_on "$today")
  if ! less_than "$spent" "$DAILY"; then
    echo "Budget spent: \$$spent of \$$DAILY today. Not started." >&2
    exit 75
  fi
  # A run may use what is left of the day, up to the per-run limit.
  left=$(awk -v d="$DAILY" -v s="$spent" \
    'BEGIN { printf "%.4f", d - s }')
  cap=$PER_RUN
  less_than "$left" "$cap" && cap=$left

  answer=$(timeout "$SECONDS_MAX" claude -p "$prompt" \
    --output-format json --max-turns "$TURNS" \
    --max-budget-usd "$cap" "$@" </dev/null)
  status=$?
  [ "$status" -eq 124 ] &&
    echo "Stopped after $SECONDS_MAX seconds." >&2
  cost=$(jq -r '.total_cost_usd // 0' <<<"$answer" 2>/dev/null)
  state=$(jq -r 'if .is_error then .subtype else "ok" end' \
    <<<"$answer" 2>/dev/null)
  printf '%s\t%s\t%s\t%s\t%s\n' "$(date +%H:%M:%S)" "$label" \
    "${cost:-0}" "${state:-killed}" "$(jq -r '.num_turns // 0' \
    <<<"$answer" 2>/dev/null)" >> "$dir/$today.tsv"
  jq -r '.result // empty' <<<"$answer" 2>/dev/null
  [ "${state:-killed}" = "ok" ] ||
    echo "Run ended with: ${state:-killed}" >&2
  exit "$status"
  ;;
*)
  sed -n '2,13p' "$0" | sed 's/^# \{0,1\}//'; exit 2 ;;
esac
