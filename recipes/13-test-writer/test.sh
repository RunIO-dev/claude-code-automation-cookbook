#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-agents.sh . || fail "agent file invalid"
export CLAUDE_PROJECT_DIR="$PWD"
hook=.claude/hooks/limit-agent-writes.sh
decision() { # agent path
  local out
  out=$(jq -n --arg a "$1" --arg f "$2" '{tool_name:"Write",
    tool_input:{file_path:$f}} + (if $a == "" then {} else
    {agent_type:$a} end)' | bash $hook)
  if [ -z "$out" ]; then echo allow
  else jq -r '.hookSpecificOutput.permissionDecision' <<<"$out"; fi
}
expect() { got=$(decision "$2" "$3")
  [ "$got" = "$1" ] || fail "$2 -> $3 gave $got, expected $1"; }

expect allow test-writer "$PWD/test/coupon.test.js"
expect allow test-writer "$PWD/test/unit/deep/a.test.js"
expect allow test-writer "$PWD/tests/a.test.js"
expect deny  test-writer "$PWD/src/coupon.js"
expect deny  test-writer "$PWD/package.json"
expect deny  test-writer "$PWD/test/../src/coupon.js"
expect deny  test-writer "/etc/hosts"
expect deny  test-writer "$PWD/testing.js"
expect allow ""            "$PWD/src/coupon.js"
expect allow code-reviewer "$PWD/src/coupon.js"
echo "PASS 13-test-writer"
