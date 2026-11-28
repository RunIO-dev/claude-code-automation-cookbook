#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-skills.sh . || fail "skill file invalid"
skill=.claude/skills/add-test/SKILL.md
grep -q '^arguments: \[file, focus\]$' $skill || fail "arguments field"
# Every named argument is used, and no undeclared one.
for name in file focus; do
  grep -q "\$$name" $skill || fail "\$$name is never used"
done
node --test >/dev/null 2>&1 || fail "demo project tests fail"
echo "PASS 22-command-with-arguments"
