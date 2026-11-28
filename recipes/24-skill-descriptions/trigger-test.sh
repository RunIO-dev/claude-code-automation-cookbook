#!/usr/bin/env bash
# Measures how reliably a skill loads. Runs every prompt in a file
# and reports whether Claude called the skill.
# Usage: ./trigger-test.sh <skill-name> [prompts-file] [model]
# Each prompt starts one short Claude Code session and costs money.
skill=${1:?usage: ./trigger-test.sh <skill-name> [prompts] [model]}
prompts=${2:-prompts.txt}
model=${3:-haiku}
right=0; total=0

while IFS=$'\t' read -r expected prompt; do
  case "$expected" in yes|no) ;; *) continue ;; esac
  used=$(claude -p "$prompt" --model "$model" --max-turns 4 \
      --allowedTools "Skill($skill)" \
      --output-format stream-json --verbose </dev/null |
    jq -r --arg s "$skill" 'select(.type == "assistant")
      | .message.content[]?
      | select(.type == "tool_use" and .name == "Skill"
               and .input.skill == $s) | "yes"' | head -n 1)
  used=${used:-no}
  total=$((total + 1))
  mark="wrong"
  [ "$used" = "$expected" ] && { mark="ok"; right=$((right + 1)); }
  printf '%-5s expected=%-3s loaded=%-3s %s\n' \
    "$mark" "$expected" "$used" "${prompt:0:44}"
done < "$prompts"
echo "$right of $total as expected"
