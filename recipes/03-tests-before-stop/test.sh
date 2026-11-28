#!/usr/bin/env bash
# Builds a throwaway git project and drives the hook through pass, fail,
# retry limit and unchanged-tree cases.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
hook="$here/.claude/hooks/tests-before-stop.sh"
fail() { echo "FAIL: $1"; exit 1; }

work=$(mktemp -d)
export TMPDIR="$work/tmp"
mkdir -p "$TMPDIR"
trap 'rm -rf "$work"' EXIT
proj="$work/project"
mkdir -p "$proj"
cp -r "$here/src" "$here/test" "$here/package.json" "$proj/"
cd "$proj" || exit 1
git init -q && git add -A && git -c user.name=t -c user.email=t@example.com commit -qm init
export CLAUDE_PROJECT_DIR="$proj"
run() { echo '{"session_id":"s1","hook_event_name":"Stop"}' | bash "$hook" 2>"$work/err" >"$work/out"; echo $?; }

# 1. Passing suite: Claude may stop.
[ "$(run)" = 0 ] || fail "passing suite should exit 0"

# 2. Unchanged tree: the suite is not run again (a broken command proves it).
[ "$(CLAUDE_TEST_CMD=false run)" = 0 ] || fail "unchanged tree should be skipped"

# 3. Break the code: blocked with the test output on stderr.
sed 's/1 + rate/1 - rate/' src/price.js >src/price.tmp && mv src/price.tmp src/price.js
[ "$(run)" = 2 ] || fail "failing suite should exit 2"
grep -q "attempt 1 of 3" "$work/err" || fail "no attempt counter in feedback"
grep -q "1190" "$work/err" || fail "test output missing from feedback"

# 4. Second failure blocks again, the third lets Claude stop with a message.
[ "$(run)" = 2 ] || fail "second failure should exit 2"
[ "$(run)" = 0 ] || fail "third failure should exit 0"
jq -e '.systemMessage | test("still fail")' "$work/out" >/dev/null || fail "no systemMessage after giving up"

# 5. Fix the code: passes and the counter is reset.
sed 's/1 - rate/1 + rate/' src/price.js >src/price.tmp && mv src/price.tmp src/price.js
[ "$(run)" = 0 ] || fail "fixed suite should exit 0"
ls "$TMPDIR"/claude-tests-before-stop/*.tries >/dev/null 2>&1 && fail "counter not reset"

echo "PASS 03-tests-before-stop"
