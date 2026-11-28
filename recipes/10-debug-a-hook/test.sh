#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
export CLAUDE_PROJECT_DIR="$PWD"
doctor=.claude/hooks/hook-doctor.sh
chmod -x fixtures/not-executable.sh 2>/dev/null || true

out=$(bash $doctor .claude/settings.json) || fail "good file: $out"
grep -q 'No problems found' <<<"$out" || fail "good file not clean"

out=$(bash $doctor fixtures/broken-settings.json) && fail "exit 0"
for want in "unknown event 'preToolUse'" "matcher 'bash'" \
  "script not found: $PWD/.claude/hooks/missing.sh" \
  'Stop: each entry needs a "hooks" array'; do
  grep -qF "$want" <<<"$out" || fail "missing: $want"
done
# The executable bit cannot be cleared on every file system.
if [ ! -x fixtures/not-executable.sh ]; then
  grep -q 'not executable' <<<"$out" || fail "missing: not executable"
fi
out=$(bash $doctor fixtures/invalid.json) && fail "invalid JSON passed"
grep -q 'not valid JSON' <<<"$out" || fail "invalid JSON not reported"

# The trace wrapper passes everything through and records it.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
printf '#!/bin/sh\ncat >/dev/null\necho out\necho why >&2\nexit 2\n' \
  > "$work/h.sh"; chmod +x "$work/h.sh" 2>/dev/null
code=0
out=$(echo '{"hook_event_name":"PreToolUse","tool_name":"Bash"}' |
  CLAUDE_PROJECT_DIR="$work" bash .claude/hooks/hook-trace.sh \
  sh "$work/h.sh" 2>"$work/err") || code=$?
[ "$code" -eq 2 ] || fail "exit code not passed through ($code)"
[ "$out" = out ] || fail "stdout not passed through"
grep -q why "$work/err" || fail "stderr not passed through"
grep -q 'exit:   2' "$work/.claude/hook-trace.log" || fail "no trace"
echo "PASS 10-debug-a-hook"
