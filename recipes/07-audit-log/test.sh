#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
hook="$PWD/.claude/hooks/audit-log.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export CLAUDE_PROJECT_DIR="$work"
log="$work/.claude/audit/$(date -u +%Y-%m-%d).jsonl"

jq -n '{hook_event_name:"PostToolUse",session_id:"0123456789abcdef",
  tool_name:"Bash",tool_input:{command:"git status"},duration_ms:41}' |
  bash "$hook"
jq -n '{hook_event_name:"PostToolUse",session_id:"0123456789abcdef",
  tool_name:"Write",tool_input:{file_path:"/srv/app/a.js",content:"x"}}' |
  bash "$hook"
jq -n '{hook_event_name:"PostToolUseFailure",session_id:"0123456789",
  tool_name:"Bash",tool_input:{command:"npm test"},
  error:"Exit code 1\nboom",duration_ms:900}' | bash "$hook"
echo 'not json' | bash "$hook" || fail "bad input must not fail the hook"

[ "$(wc -l < "$log")" -eq 3 ] || fail "expected 3 lines"
line() { sed -n "$1p" "$log"; }
[ "$(line 1 | jq -r '.tool + " " + .target + " " + .session')" = \
  "Bash git status 01234567" ] || fail "line 1 wrong: $(line 1)"
[ "$(line 1 | jq -r .ok)" = true ] || fail "ok flag wrong"
[ "$(line 2 | jq -r .target)" = "/srv/app/a.js" ] || fail "line 2 wrong"
line 2 | grep -q '"content"' && fail "file content must not be logged"
[ "$(line 3 | jq -r '.ok')" = false ] || fail "failure not marked"
line 3 | jq -e '.error | startswith("Exit code 1")' >/dev/null ||
  fail "error text missing"
echo "PASS 07-audit-log"
