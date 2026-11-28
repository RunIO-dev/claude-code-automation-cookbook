#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
for f in mcp_stdio.py flags_server.py; do
  cmp -s servers/$f ../30-own-mcp-server/servers/$f ||
    fail "$f differs from recipe 30"
done
bash ../../tests/check-agents.sh . || fail "agent file invalid"
s=.claude/settings.json
# Every rule must name a tool that the server really offers.
tools=$(python3 servers/try_server.py servers/flags_server.py list |
  sed 's/:.*//')
for rule in $(jq -r '.permissions[] | .[]' $s); do
  grep -qx "${rule#mcp__flags__}" <<<"$tools" ||
    fail "rule $rule names no tool of the flags server"
done
jq -e '.permissions.deny | index("mcp__flags__set_flag")' $s \
  >/dev/null || fail "set_flag must be denied"
grep -q '^tools:.*set_flag' .claude/agents/flag-reader.md &&
  fail "the reader agent must not have set_flag"
echo "PASS 31-limit-mcp-tools"
