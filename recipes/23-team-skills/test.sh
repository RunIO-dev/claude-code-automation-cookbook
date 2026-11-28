#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
cmp -s scripts/check-skills.sh ../../tests/check-skills.sh ||
  fail "scripts/check-skills.sh differs from tests/check-skills.sh"
bash scripts/check-skills.sh . || fail "skill files invalid"
out=$(bash scripts/skills-index.sh)
want='| `pr-description` | whole repository |'
grep -qF "$want" <<<"$out" || fail "index row for pr-description"
want='| `component` | packages/web | Claude |'
grep -qF "$want" <<<"$out" || fail "index row for component"

# The checker must reject the broken skill in tests/fixtures/.
out=$(bash scripts/check-skills.sh ../../tests/fixtures/bad-skill) && fail "bad skill passed"
for want in "unknown field 'descripton'" \
  "unknown field 'allowed_tools'" "description too short" \
  "name 'Bad Name'" "missing file 'missing.md'"; do
  grep -qF "$want" <<<"$out" || fail "checker missed: $want"
done
echo "PASS 23-team-skills"
