#!/usr/bin/env bash
# Runs the command from settings.json the way Claude Code would.
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
cmd=$(jq -r '.hooks.PreToolUse[0].hooks[0].command' .claude/settings.json)
rm -f .claude/commands.log
echo '{"tool_name":"Bash","tool_input":{"command":"echo hello"}}' | bash -c "$cmd"
echo '{"tool_name":"Bash","tool_input":{"command":"date"}}' | bash -c "$cmd"
[ "$(cat .claude/commands.log)" = "echo hello
date" ] || fail "log does not hold the two commands"
rm -f .claude/commands.log
echo "PASS 00-first-hook"
