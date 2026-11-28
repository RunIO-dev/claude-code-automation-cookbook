#!/usr/bin/env bash
# Prints one line per pre-deployment fact, starting with PASS, FAIL
# or INFO. Always exits 0: the skill reads the lines.
# Usage: preflight.sh [version]
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
RELEASE_BRANCH="${RELEASE_BRANCH:-main}"
TEST_CMD="${DEPLOY_TEST_CMD:-node --test}"
wanted=$1
line() { printf '%s  %s\n' "$1" "$2"; }

branch=$(git branch --show-current 2>/dev/null)
if [ "$branch" = "$RELEASE_BRANCH" ]; then line PASS "on branch $branch"
else line FAIL "on branch '$branch', releases go from $RELEASE_BRANCH"
fi

dirty=$(git status --porcelain 2>/dev/null | wc -l)
if [ "$dirty" -eq 0 ]; then line PASS "working tree is clean"
else line FAIL "$dirty uncommitted or untracked file(s)"; fi

if $TEST_CMD >/dev/null 2>&1; then line PASS "tests pass ($TEST_CMD)"
else line FAIL "tests fail ($TEST_CMD)"; fi

version=$(jq -r '.version // empty' package.json 2>/dev/null)
tag=$(git describe --tags --abbrev=0 2>/dev/null)
line INFO "package.json: ${version:-none}, last tag: ${tag:-none}"
if [ -n "$wanted" ] && [ "$wanted" != "$version" ]; then
  line FAIL "asked for $wanted but package.json says ${version:-none}"
fi
if [ -n "$tag" ] && [ "v$version" = "$tag" ]; then
  line FAIL "version $version is already tagged, bump it first"
fi

if [ -n "$version" ] && grep -qF "[$version]" CHANGELOG.md 2>/dev/null
then line PASS "CHANGELOG.md has an entry for $version"
else line FAIL "CHANGELOG.md has no entry for ${version:-the version}"
fi

if [ -n "$tag" ]; then
  line INFO "$(git rev-list --count "$tag"..HEAD) commit(s) since $tag"
fi
exit 0
