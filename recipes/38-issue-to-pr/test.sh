#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
jq empty "$here/pipeline/plan-schema.json" || fail "plan schema"
cmp -s "$here/pipeline/review-schema.json" \
  "$here/../33-pr-review/scripts/review-schema.json" ||
  fail "review schema differs from recipe 33"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/test" "$here/pipeline" "$here/issues" \
  "$here/package.json" "$work/repo/"
cd "$work/repo"
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
g init -q -b main . && g add -A && g commit -q -m "Start"

# A fake claude that plays the three stages. The stage is recognized
# by the first word of the prompt.
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
cat >/dev/null
out() { printf '{"is_error":false,"total_cost_usd":0.01,"num_turns":3,
"result":"ok","structured_output":%s}\n' "$1"; }
case "$2" in
Plan*) out "{\"ready\":$FAKE_READY,\"question\":\"Which rate?\",
  \"summary\":\"Add a helper.\",\"steps\":[\"src/extra.js: add it\"],
  \"assumptions\":[\"Named extra\"],\"files\":[\"src/extra.js\"]}" ;;
Implement*)
  [ "$FAKE_BREAK" = yes ] && echo "export const x = ;" > src/cart.js
  echo "export const extra = 1;" > src/extra.js
  out '""' ;;
Review*) out "{\"summary\":\"Looks fine.\",\"findings\":[$FAKE_FINDING]}" ;;
esac
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH" FAKE_READY=true FAKE_BREAK=no
export FAKE_FINDING=""
run() { code=0
  out=$(bash pipeline/issue-to-pr.sh issues/coupon-percent.md 2>&1) ||
    code=$?; }
branch=issue/reject-coupons-with-a-percentage-outside
reset() { g switch -q main; g branch -q -D "$branch" 2>/dev/null || true
  g reset -q --hard; g clean -qfd; }

# The whole pipeline.
run; [ "$code" -eq 0 ] || fail "happy path: $out"
[ "$(git branch --show-current)" = "$branch" ] || fail "branch"
git show --stat HEAD | grep -q 'src/extra.js' || fail "not committed"
grep -q '^total  *3.00 cents' <<<"$out" || fail "stage summary: $out"
pr=.git/pipeline/pr.md
grep -q '^- src/extra.js: add it$' $pr || fail "steps in description"
grep -q '^- Named extra$' $pr || fail "assumptions in description"
[ -z "$(git status --porcelain)" ] || fail "pipeline files in the tree"
reset

# The plan stage says the issue is not ready.
FAKE_READY=false run
[ "$code" -eq 1 ] || fail "unready issue must stop"
grep -q 'not ready: Which rate?' <<<"$out" || fail "question: $out"
[ "$(git branch --show-current)" = main ] || fail "back on main"
git rev-parse -q --verify "$branch" >/dev/null && fail "branch kept"

# The change breaks the tests.
FAKE_BREAK=yes run
[ "$code" -eq 1 ] || fail "failing tests must stop"
grep -q 'tests fail after the change' <<<"$out" || fail "$out"
reset

# The review finds a critical problem: stop, keep the branch.
FAKE_FINDING='{"severity":"critical","file":"src/extra.js","line":1,
  "problem":"Wrong value","fix":"Use 2"}' run
[ "$code" -eq 1 ] || fail "critical finding must stop"
grep -q '1 critical problem' <<<"$out" || fail "$out"
git rev-parse -q --verify "$branch" >/dev/null || fail "branch lost"
reset

# A dirty tree is refused before anything happens.
echo x > stray.txt
run; [ "$code" -eq 1 ] || fail "dirty tree"
grep -q 'not clean' <<<"$out" || fail "$out"
echo "PASS 38-issue-to-pr"
