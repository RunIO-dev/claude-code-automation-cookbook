#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
grep -q 'scripts/fix-tests.sh' "$here/ci/fix-ci.yml" || fail "workflow"
grep -q "startsWith(github.event.workflow_run.head_branch, 'claude/')" \
  "$here/ci/fix-ci.yml" || fail "workflow must not react to itself"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/test" "$here/scripts" "$here/package.json" \
  "$work/repo/"
cd "$work/repo"
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
g init -q -b main . && g add -A && g commit -q -m "Start"

# A fake claude that performs the edit named in $FAKE_EDIT.
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
cat >/dev/null
echo run >> "$(dirname "$0")/calls.log"
case "$FAKE_EDIT" in
  good) sed -i 's/l.quantity/l.qty/' src/cart.js ;;
  test) echo "// weakened" >> test/cart.test.js ;;
  huge) seq 1 100 | sed 's|^|// line |' >> src/cart.js
        sed -i 's/l.quantity/l.qty/' src/cart.js ;;
  none) ;;
esac
echo '{"result":"done","is_error":false}'
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH"
: > "$work/bin/calls.log"
calls() { wc -l < "$work/bin/calls.log"; }
run() { code=0; out=$(bash scripts/fix-tests.sh 2>&1) || code=$?; }

# Passing tests: Claude is not called.
run; [ "$code" -eq 0 ] || fail "passing tests: $out"
[ "$(calls)" -eq 0 ] || fail "claude called although tests pass"

# A dirty tree is refused.
echo x > stray.txt
run; [ "$code" -eq 2 ] || fail "dirty tree must exit 2"
unlink stray.txt

# Break the code and commit the break.
sed -i 's/l.price \* l.qty/l.price * l.quantity/' src/cart.js
g commit -q -am "Break subtotal"

FAKE_EDIT=good; export FAKE_EDIT
run; [ "$code" -eq 0 ] || fail "good fix: $out"
grep -q 'Tests pass after 1 attempt' <<<"$out" || fail "message: $out"
[ -n "$(git status --porcelain)" ] || fail "fix must stay in the tree"
g reset -q --hard

FAKE_EDIT=test
run; [ "$code" -eq 3 ] || fail "edit to a test must exit 3: $out"
[ -z "$(git status --porcelain)" ] || fail "tree not restored"

FAKE_EDIT=huge
run; [ "$code" -eq 3 ] || fail "huge change must exit 3: $out"
[ -z "$(git status --porcelain)" ] || fail "tree not restored (huge)"

FAKE_EDIT=none
: > "$work/bin/calls.log"
run; [ "$code" -eq 1 ] || fail "no fix must exit 1: $out"
[ "$(calls)" -eq 1 ] || fail "no change must stop at once"
grep -q 'Claude changed nothing' <<<"$out" || fail "message: $out"
[ -z "$(git status --porcelain)" ] || fail "tree not restored (none)"
echo "PASS 34-fix-failing-tests"
