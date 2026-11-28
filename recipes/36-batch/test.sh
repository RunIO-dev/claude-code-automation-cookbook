#!/usr/bin/env bash
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
fail() { echo "FAIL: $1"; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/repo" "$work/bin"
cp -r "$here/src" "$here/scripts" "$here/prompts" "$work/repo/"
cd "$work/repo"

# A fake claude: records the file it was asked about, waits a
# moment, and fails for any file named in $FAKE_FAIL.
cat > "$work/bin/claude" <<'FAKE'
#!/bin/sh
file=$(printf '%s' "$2" | sed -n 's/^The file to work on is: //p')
echo "$file" >> "$(dirname "$0")/calls.log"
sleep 0.3
case " $FAKE_FAIL " in *" $file "*)
  echo '{"is_error":true,"subtype":"error_max_turns",
"total_cost_usd":0.004}'; exit 1 ;; esac
echo '{"is_error":false,"result":"2","total_cost_usd":0.005}'
FAKE
chmod +x "$work/bin/claude"
export PATH="$work/bin:$PATH" FAKE_FAIL=""
calls() { sort "$work/bin/calls.log" | tr '\n' ' '; }

# Four files, all succeed.
out=$(bash scripts/batch.sh prompts/add-jsdoc.md src/*.js)
[ "$(grep -c '^done ' <<<"$out")" -eq 4 ] || fail "4 done: $out"
grep -q '4 of 4 files done, 2 cents in total' <<<"$out" ||
  fail "summary: $out"

# A second start skips everything and calls nothing.
: > "$work/bin/calls.log"
out=$(bash scripts/batch.sh prompts/add-jsdoc.md src/*.js)
[ "$(grep -c '^skip ' <<<"$out")" -eq 4 ] || fail "4 skipped: $out"
[ ! -s "$work/bin/calls.log" ] || fail "claude called for done files"

# A changed prompt starts again. One file fails, and only that file
# is repeated on the next start.
echo "Also add a file header." >> prompts/add-jsdoc.md
export FAKE_FAIL="src/coupon.js"
code=0
out=$(bash scripts/batch.sh prompts/add-jsdoc.md src/*.js) || code=$?
[ "$code" -ne 0 ] || fail "a failed file must fail the batch"
grep -q 'FAIL  src/coupon.js (error_max_turns)' <<<"$out" || fail "$out"
grep -q '3 of 4 files done' <<<"$out" || fail "summary 2: $out"
: > "$work/bin/calls.log"
export FAKE_FAIL=""
out=$(bash scripts/batch.sh prompts/add-jsdoc.md src/*.js)
[ "$(calls)" = "src/coupon.js " ] || fail "repeat only the failure"

# The files are worked on in parallel: four files with a 0.3 second
# wait each must take clearly less than 1.2 seconds with 4 jobs.
echo "Third prompt." >> prompts/add-jsdoc.md
start=$(date +%s%N)
BATCH_JOBS=4 bash scripts/batch.sh prompts/add-jsdoc.md src/*.js \
  >/dev/null
ms=$(( ($(date +%s%N) - start) / 1000000 ))
[ "$ms" -lt 1000 ] || fail "not parallel: ${ms} ms"
echo "PASS 36-batch"
