#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-skills.sh . || fail "skill file invalid"
skill=.claude/skills/commit-message/SKILL.md
# Every injected command must be covered by allowed-tools.
allowed=$(sed -n 's/^allowed-tools: *//p' $skill)
while IFS= read -r cmd; do
  verb=$(awk '{print $1 " " $2}' <<<"$cmd")
  grep -qF "Bash($verb *)" <<<"$allowed" ||
    fail "injected command not pre-approved: $cmd"
done < <(grep -oE '^!`[^`]+`' $skill | sed 's/^!`//; s/`$//')
echo "PASS 19-first-skill"
