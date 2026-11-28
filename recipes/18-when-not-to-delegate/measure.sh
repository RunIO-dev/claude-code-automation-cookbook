#!/usr/bin/env bash
# Runs one question twice, answered directly and delegated to a
# subagent, and prints time, cost and turns for both.
# Usage: ./measure.sh "question" [model]
# This script starts Claude Code two times and therefore costs money.
question=${1:?usage: ./measure.sh \"question\" [model]}
model=${2:-haiku}

run() { # label, prompt, extra flags
  local label=$1 prompt=$2; shift 2
  claude -p "$prompt" --model "$model" --output-format json "$@" \
    </dev/null |
    jq -r --arg l "$label" '[$l, (.duration_ms / 1000 | tostring),
      (.total_cost_usd * 100 | . * 100 | round / 100 | tostring),
      (.num_turns | tostring),
      ([.modelUsage[]?.outputTokens] | add | tostring)] | @tsv'
}

printf 'mode\tseconds\tcents\tturns\toutput tokens\n'
run direct "$question" --disallowedTools Agent
run delegated "Use one general-purpose subagent to answer this and
wait for it. Do not look at the code yourself. $question"
