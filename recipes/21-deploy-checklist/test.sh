#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
bash "$here/../../tests/check-skills.sh" "$here" || fail "skill invalid"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cp -r "$here/." "$work/"; cd "$work"; rm -rf .git
export CLAUDE_PROJECT_DIR="$work"
pre=.claude/skills/deploy-check/scripts/preflight.sh
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
g init -q -b main . && g add -A && g commit -q -m "Release 1.0.0"
g tag v1.0.0

out=$(bash $pre)
grep -q 'PASS  on branch main' <<<"$out" || fail "branch: $out"
grep -q 'PASS  working tree is clean' <<<"$out" || fail "clean"
grep -q 'PASS  tests pass' <<<"$out" || fail "tests"
grep -q 'FAIL  CHANGELOG.md has no entry for 1.1.0' <<<"$out" ||
  fail "changelog: $out"

printf '\n## [1.1.0]\n\n- Coupons.\n' >> CHANGELOG.md
echo "export const broken = ;" > src/broken.js
echo "import '../src/broken.js';" > test/broken.test.js
g checkout -q -b feature/x
out=$(bash $pre 2.0.0)
grep -q "FAIL  on branch 'feature/x'" <<<"$out" || fail "branch 2"
grep -q 'FAIL  3 uncommitted' <<<"$out" || fail "dirty: $out"
grep -q 'FAIL  tests fail' <<<"$out" || fail "tests 2"
grep -q 'FAIL  asked for 2.0.0' <<<"$out" || fail "wanted version"
grep -q 'PASS  CHANGELOG.md has an entry for 1.1.0' <<<"$out" ||
  fail "changelog 2"
echo "PASS 21-deploy-checklist"
