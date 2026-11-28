#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
jq empty "$here/pipeline/refactor-plan-schema.json" || fail "plan schema"
jq empty "$here/pipeline/refactor-review-schema.json" ||
  fail "review schema"
cmp -s "$here/pipeline/stage.sh" \
  "$here/../38-issue-to-pr/pipeline/stage.sh" ||
  fail "stage.sh differs from recipe 38"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/test" "$here/pipeline" "$here/package.json" \
  "$work/repo/"
cd "$work/repo"
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
g init -q -b main . && g add -A && g commit -q -m "Start"

# A fake claude that plays the four kinds of stage. The stage is
# recognized by the first word of the prompt. It also records the
# options it was called with.
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
cat >/dev/null
printf '%s\n' "$@" >> "$FAKE_ARGS"
out() { printf '{"is_error":false,"total_cost_usd":0.01,"num_turns":2,
"result":"ok","structured_output":%s}\n' "$1"; }
case "$2" in
Plan*) out '{"summary":"Two small steps.","files":["src/coupon.js"],
  "steps":[
   {"title":"Extract one","what":"Move it.","files":["src/coupon.js"]},
   {"title":"Extract two","what":"Move it.","files":["src/coupon.js"]}
  ]}' ;;
Before*)
  [ "$FAKE_PIN" = source ] && echo "// touched" >> src/coupon.js
  echo 'import "node:test";' > test/pin.test.js
  out '""' ;;
Do*)
  n=$(cat "$FAKE_COUNT" 2>/dev/null || echo 0); n=$((n + 1))
  echo "$n" > "$FAKE_COUNT"
  echo "// step $n" >> src/coupon.js
  [ "$FAKE_STEP$n" = break2 ] && echo "export const x = ;" > src/cart.js
  [ "$FAKE_STEP$n" = tests2 ] && echo "// easier" >> test/pin.test.js
  out '""' ;;
This*) out "{\"behavior_changed\":$FAKE_CHANGED,
  \"summary\":\"Compared both versions.\",\"differences\":[]}" ;;
esac
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH" FAKE_ARGS="$work/args"
export FAKE_COUNT="$work/count" FAKE_PIN=ok FAKE_STEP=ok
export FAKE_CHANGED=false
run() { code=0; rm -f "$FAKE_COUNT"
  out=$(bash pipeline/refactor.sh "Tidy the coupon code" 2>&1) ||
    code=$?; }
reset() { g switch -q main; g reset -q --hard; g clean -qfd
  for b in $(git branch --list 'refactor/*' --format='%(refname:short)')
  do g branch -q -D "$b"; done; }
commits() { git log --format=%s main..HEAD; }

# The whole pipeline: one commit for the tests, one per step.
run; [ "$code" -eq 0 ] || fail "happy path: $out"
case "$(git branch --show-current)" in refactor/*) ;; *) fail "branch";; esac
[ "$(commits | tr '\n' '|')" = \
  "refactor: Extract two|refactor: Extract one|test: pin behavior before refactoring|" ] ||
  fail "commits: $(commits)"
grep -q '^total  *5.00 cents' <<<"$out" || fail "summary: $out"
[ -z "$(git status --porcelain)" ] || fail "pipeline files in the tree"
# The test command must reach claude as one word.
grep -qx 'Read,Grep,Glob,Edit,Write,Bash(node --test),Bash(node --test \*)' \
  "$FAKE_ARGS" || fail "allowedTools was split into words"
reset

# The pin stage may write tests only.
FAKE_PIN=source run
[ "$code" -eq 1 ] || fail "pin stage changed source and went on"
grep -q 'pin stage changed source' <<<"$out" || fail "$out"
[ -z "$(git status --porcelain)" ] || fail "pin changes not undone"
reset

# Step 2 breaks the tests: it is undone, step 1 stays committed.
FAKE_STEP=break run
[ "$code" -eq 1 ] || fail "failing step must stop"
grep -q 'tests fail after step 2: Extract two' <<<"$out" || fail "$out"
[ "$(commits | head -1)" = "refactor: Extract one" ] || fail "step 1 lost"
[ -z "$(git status --porcelain)" ] || fail "step 2 not undone"
grep -q 'step 2' src/coupon.js && fail "step 2 still in the file"
reset

# Step 2 edits a test: undone as well.
FAKE_STEP=tests run
[ "$code" -eq 1 ] || fail "a step that edits tests must stop"
grep -q 'step 2 edited tests' <<<"$out" || fail "$out"
[ -z "$(git status --porcelain)" ] || fail "test edit not undone"
reset

# The review says the behavior changed: exit 1, branch kept.
FAKE_CHANGED=true run
[ "$code" -eq 1 ] || fail "changed behavior must stop"
grep -q 'review says the behavior changed' <<<"$out" || fail "$out"
[ "$(commits | wc -l)" -eq 3 ] || fail "branch not kept"
reset

# A dirty tree is refused before anything happens.
echo x > stray.txt
run; [ "$code" -eq 1 ] || fail "dirty tree"
grep -q 'not clean' <<<"$out" || fail "$out"
echo "PASS 39-safe-refactor"
