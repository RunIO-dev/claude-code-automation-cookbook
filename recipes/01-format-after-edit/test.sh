#!/usr/bin/env bash
# Feeds the hook the JSON Claude Code would send and checks the result.
set -euo pipefail
cd "$(dirname "$0")"
export CLAUDE_PROJECT_DIR="$PWD"
hook=.claude/hooks/format-file.sh
[ -x node_modules/.bin/prettier ] || npm install --silent --no-audit --no-fund

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $1"; exit 1; }

# 1. An unformatted file is rewritten and Claude is told about it.
printf "const a = {x:1,y:2}\nconsole.log( 'hi' )\n" >"$tmp/messy.js"
out=$(jq -n --arg f "$tmp/messy.js" '{hook_event_name:"PostToolUse",tool_name:"Write",tool_input:{file_path:$f}}' | bash $hook)
grep -q 'console.log("hi");' "$tmp/messy.js" || fail "file was not formatted"
jq -e '.hookSpecificOutput.additionalContext | test("formatter rewrote")' <<<"$out" >/dev/null || fail "no context for Claude"

# 2. A file that is already formatted produces no output.
out=$(jq -n --arg f "$tmp/messy.js" '{tool_input:{file_path:$f}}' | bash $hook)
[ -z "$out" ] || fail "output for an unchanged file"

# 3. An unknown extension and a missing file both exit 0 silently.
echo "x" >"$tmp/notes.xyz"
jq -n --arg f "$tmp/notes.xyz" '{tool_input:{file_path:$f}}' | bash $hook
jq -n '{tool_input:{file_path:"/nonexistent/file.js"}}' | bash $hook
echo '{}' | bash $hook

echo "PASS 01-format-after-edit"
