#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
jq empty "$here/pipeline/release-notes-schema.json" || fail "schema"
jq empty "$here/pipeline/release-check-schema.json" || fail "schema"
cmp -s "$here/pipeline/stage.sh" \
  "$here/../38-issue-to-pr/pipeline/stage.sh" ||
  fail "stage.sh differs from recipe 38"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/test" "$here/pipeline" "$here/package.json" \
  "$here/demo-history.sh" "$work/repo/"
cd "$work/repo"
g() { git -c user.name=t -c user.email=t@example.com "$@"; }
git init -q -b main . && bash demo-history.sh >/dev/null
node --test >/dev/null 2>&1 || fail "the demo history breaks the tests"

# A fake claude that plays the two stages.
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
cat > "$FAKE_INPUT.$$"; mv "$FAKE_INPUT.$$" "$FAKE_INPUT"
out() { printf '{"is_error":false,"total_cost_usd":0.01,"num_turns":2,
"result":"ok","structured_output":%s}\n' "$1"; }
case "$2" in
Write*) out "{\"bump\":\"$FAKE_BUMP\",\"reason\":\"The cart commit.\",
  \"added\":[\"Lines can be removed from the cart.\"],\"changed\":[],
  \"fixed\":[\"Coupons over 100 percent are refused.\"],
  \"breaking\":[]}" ;;
You*) out "{\"go\":$FAKE_GO,\"problems\":[$FAKE_PROBLEM]}" ;;
esac
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH" FAKE_INPUT="$work/input"
export FAKE_BUMP=minor FAKE_GO=true FAKE_PROBLEM=""
run() { code=0
  out=$(bash pipeline/release.sh "$@" 2>&1) || code=$?; }
start=$(git rev-parse HEAD)
reset() { g reset -q --hard "$start"; g clean -qfd
  for t in $(git tag --list 'v*'); do
    [ "$t" = v1.2.0 ] || g tag -d "$t" >/dev/null; done; }

# The whole pipeline, with the version taken from the notes stage.
run; [ "$code" -eq 0 ] || fail "happy path: $out"
[ "$(git log -1 --format=%s)" = "release: v1.3.0" ] || fail "commit"
[ "$(jq -r .version package.json)" = 1.3.0 ] || fail "version"
git tag -n9 v1.3.0 | grep -q 'Lines can be removed' || fail "tag text"
[ "$(sed -n 3p CHANGELOG.md)" = "## [1.3.0] - $(date +%F)" ] ||
  fail "changelog heading: $(head -4 CHANGELOG.md)"
grep -q '^### Added$' CHANGELOG.md || fail "Added section"
grep -q '^### Changed$' CHANGELOG.md && fail "empty section printed"
grep -q 'git push origin main v1.3.0' <<<"$out" || fail "push hint"
[ -z "$(git status --porcelain)" ] || fail "tree not clean"
grep -q 'The changelog entry:' "$FAKE_INPUT" || fail "check input"
grep -q 'refactor: clearer name' "$FAKE_INPUT" || fail "commit list"

# A second release puts its entry above the first one.
echo "// more" >> src/cart.js; g commit -q -am "fix: more"
FAKE_BUMP=patch run; [ "$code" -eq 0 ] || fail "second release: $out"
[ "$(grep -c '^## \[' CHANGELOG.md)" -eq 2 ] || fail "two entries"
[ "$(grep -m1 '^## \[' CHANGELOG.md | cut -c1-10)" = "## [1.3.1]" ] ||
  fail "newest entry first"
reset

# A larger version than suggested is allowed, a smaller one is not.
run major; [ "$code" -eq 0 ] || fail "major: $out"
git rev-parse -q --verify refs/tags/v2.0.0 >/dev/null || fail "v2.0.0"
reset
run patch
[ "$code" -eq 1 ] || fail "patch below the suggestion must stop"
grep -q 'you asked for patch, the commits look like minor' <<<"$out" ||
  fail "$out"
[ -z "$(git status --porcelain)" ] || fail "files left after refusal"

# NO-GO: nothing committed, nothing tagged, no changelog left over.
FAKE_GO=false FAKE_PROBLEM='"The entry leaves out the coupon fix."' run
[ "$code" -eq 1 ] || fail "NO-GO must stop"
grep -q 'NO-GO: The entry leaves out the coupon fix.' <<<"$out" ||
  fail "$out"
[ "$(git rev-parse HEAD)" = "$start" ] || fail "committed after NO-GO"
[ "$(git tag --list 'v*')" = v1.2.0 ] || fail "tagged after NO-GO"
[ -z "$(git status --porcelain)" ] || fail "files left after NO-GO"

# Preflight: wrong branch, version mismatch, nothing to release.
g switch -q -c side; run
grep -q 'releases are made from main' <<<"$out" || fail "branch: $out"
g switch -q main; g branch -q -D side
jq '.version = "9.9.9"' package.json > p.json && mv p.json package.json
g commit -q -am "chore: wrong version"; run
grep -q 'package.json says 9.9.9' <<<"$out" || fail "mismatch: $out"
reset
g tag -a v1.2.1 -m x; run
grep -q 'no commits since v1.2.1' <<<"$out" || fail "empty: $out"
echo "PASS 40-release"
