#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-skills.sh .claude || fail "skill file invalid"
grep -qF "$(cat variants/specific.txt)" .claude/skills/money/SKILL.md ||
  fail "SKILL.md does not use the specific description"

# A fake claude: it "loads" the skill only for prompts about tax.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat > "$work/claude" <<'FAKE'
#!/bin/sh
case "$2" in *tax*)
  echo '{"type":"assistant","message":{"content":[{"type":"tool_use",
"name":"Skill","input":{"skill":"money"}}]}}' | tr -d '\n'; echo ;;
*) echo '{"type":"assistant","message":{"content":[{"type":"text",
"text":"ok"}]}}' | tr -d '\n'; echo ;;
esac
FAKE
chmod +x "$work/claude"
printf 'yes\tAdd tax\nyes\tSplit a total\nno\tRename l\n# note\n' \
  > "$work/prompts.txt"
out=$(PATH="$work:$PATH" bash trigger-test.sh money "$work/prompts.txt")
grep -q '^ok    expected=yes loaded=yes Add tax' <<<"$out" ||
  fail "row 1: $out"
grep -q '^wrong expected=yes loaded=no  Split a total' <<<"$out" ||
  fail "row 2: $out"
grep -q '^ok    expected=no  loaded=no  Rename l' <<<"$out" ||
  fail "row 3: $out"
grep -q '^2 of 3 as expected$' <<<"$out" || fail "summary: $out"
echo "PASS 24-skill-descriptions"
