#!/usr/bin/env bash
# Stop hook: Claude may not finish a turn while the test suite fails.
# - Runs only when the code changed since the last passing run.
# - Gives Claude MAX_ATTEMPTS tries per session, then lets it stop and
#   report, so a test it cannot fix never becomes an endless loop.

TEST_CMD="${CLAUDE_TEST_CMD:-node --test}"
MAX_ATTEMPTS=3

input=$(cat)
session=$(jq -r '.session_id // "nosession"' <<<"$input")
cd "${CLAUDE_PROJECT_DIR:-$PWD}" || exit 0
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

state_dir="${TMPDIR:-/tmp}/claude-tests-before-stop"
mkdir -p "$state_dir"
key=$(pwd | cksum | cut -d' ' -f1)
passed_file="$state_dir/$key.passed"
tries_file="$state_dir/$key.$session.tries"

# Fingerprint of the working tree:
# commit, tracked changes, untracked files.
fingerprint=$({
  git rev-parse HEAD 2>/dev/null
  git diff HEAD 2>/dev/null
  git ls-files --others --exclude-standard -z | xargs -0 -r cksum
} | cksum)

# Nothing changed since the suite last passed: let Claude stop.
if [ -f "$passed_file" ] &&
  [ "$(cat "$passed_file")" = "$fingerprint" ]; then
  exit 0
fi

if output=$($TEST_CMD 2>&1); then
  echo "$fingerprint" >"$passed_file"
  rm -f "$tries_file"
  exit 0
fi

tries=$(($(cat "$tries_file" 2>/dev/null || echo 0) + 1))
echo "$tries" >"$tries_file"

if [ "$tries" -ge "$MAX_ATTEMPTS" ]; then
  rm -f "$tries_file"
  msg="Tests still fail after $MAX_ATTEMPTS attempts."
  msg="$msg Claude was allowed to stop."
  jq -n --arg msg "$msg" '{systemMessage: $msg}'
  exit 0
fi

{
  echo "The test suite fails (attempt $tries of $MAX_ATTEMPTS)."
  echo "Fix the code, not the tests, then finish."
  echo "Command: $TEST_CMD"
  echo "$output" | tail -n 40
} >&2
exit 2
