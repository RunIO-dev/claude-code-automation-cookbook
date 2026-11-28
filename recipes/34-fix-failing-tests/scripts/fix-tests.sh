#!/usr/bin/env bash
# Runs the tests. When they fail, lets Claude Code try to fix the
# source code, inside fixed limits. Leaves the fix uncommitted.
# Exit code: 0 tests pass, 1 not fixed, 2 cannot start, 3 limit hit.
# When the script exits with 1 or 3, the working tree is restored.
set -u
TEST_CMD="${FIX_TEST_CMD:-node --test}"
MODEL="${FIX_MODEL:-sonnet}"
MAX_ATTEMPTS="${FIX_MAX_ATTEMPTS:-2}"
MAX_CHANGED_LINES="${FIX_MAX_CHANGED_LINES:-60}"
MAX_USD="${FIX_MAX_USD:-0.50}"
# Paths that the fix may not touch, as git pathspecs.
PROTECTED="${FIX_PROTECTED:-test tests .github package.json}"

if [ -n "$(git status --porcelain)" ]; then
  echo "The working tree is not clean. Refusing to start."; exit 2
fi
restore() { git reset -q --hard && git clean -qfd; }
log=$(mktemp)

attempt=0
while true; do
  if $TEST_CMD >"$log" 2>&1; then
    if [ "$attempt" -eq 0 ]; then echo "Tests pass. Nothing to do."
    else echo "Tests pass after $attempt attempt(s)."; git diff --stat
    fi
    unlink "$log"; exit 0
  fi
  if [ "$attempt" -ge "$MAX_ATTEMPTS" ]; then
    echo "Tests still fail after $MAX_ATTEMPTS attempt(s). Giving up."
    restore; unlink "$log"; exit 1
  fi
  attempt=$((attempt + 1))
  echo "Tests fail. Attempt $attempt of $MAX_ATTEMPTS."

  tail -n 150 "$log" | claude -p "The test command '$TEST_CMD' fails.
Its output is in the input. Find the defect in the source code and
fix it with the smallest change that is correct.
Rules: do not edit tests, CI files or package.json. Do not skip,
delete or weaken a test. If the test itself is wrong, change nothing
and explain why." \
    --model "$MODEL" --output-format json \
    --permission-mode acceptEdits \
    --allowedTools "Read,Grep,Glob,Edit,Bash($TEST_CMD *)" \
    --max-turns 20 --max-budget-usd "$MAX_USD" >"$log.answer"
  jq -r '"Claude: \(.result // .subtype)" | .[0:600]' "$log.answer"
  unlink "$log.answer"

  if [ -z "$(git status --porcelain)" ]; then
    echo "Claude changed nothing. A person has to look at this."
    unlink "$log"; exit 1
  fi
  # Guard 1: changes to protected paths are thrown away.
  # shellcheck disable=SC2086
  touched=$(git status --porcelain -- $PROTECTED)
  if [ -n "$touched" ]; then
    echo "The fix touched protected paths. Stopping:"; echo "$touched"
    restore; unlink "$log"; exit 3
  fi
  # Guard 2: a large change is not a fix for a failing test.
  changed=$(git diff --numstat |
    awk '{ n += $1 + $2 } END { print n + 0 }')
  if [ "$changed" -gt "$MAX_CHANGED_LINES" ]; then
    echo "The fix changes $changed lines, limit is $MAX_CHANGED_LINES."
    restore; unlink "$log"; exit 3
  fi
done
