#!/usr/bin/env bash
# A refactoring in small, tested steps: plan, pin the behavior with
# tests, change one step at a time, test after each step, review.
# Usage: pipeline/refactor.sh "<goal>"
# The work happens on a new branch. Nothing is pushed.
set -u
goal=${1:?usage: refactor.sh \"<goal>\"}
here=$(cd "$(dirname "$0")" && pwd)
source "$here/stage.sh"
TEST_CMD="${PIPELINE_TEST_CMD:-node --test}"
TEST_PATHS="${PIPELINE_TEST_PATHS:-test tests}"
# Options are arrays: "Bash(node --test *)" must stay one word.
READ=(--tools Read,Grep,Glob --permission-mode dontAsk)
EDIT=(--permission-mode acceptEdits --max-turns 30
  --max-budget-usd 1.00 --allowedTools
  "Read,Grep,Glob,Edit,Write,Bash($TEST_CMD),Bash($TEST_CMD *)")
commit() {
  git add -A
  git -c user.name="${GIT_AUTHOR_NAME:-pipeline}" \
      -c user.email="${GIT_AUTHOR_EMAIL:-pipeline@localhost}" \
      commit -q -m "$1"
}
undo() { git reset -q --hard && git clean -qfd; }
# shellcheck disable=SC2086
tests_changed() { [ -n "$(git status --porcelain -- $TEST_PATHS)" ]; }
# shellcheck disable=SC2086
not_tests=$(printf ':!%s ' $TEST_PATHS)
# shellcheck disable=SC2086
other_changed() { [ -n "$(git status --porcelain -- . $not_tests)" ]; }

[ -z "$(git status --porcelain)" ] ||
  die "the working tree is not clean"
$TEST_CMD >/dev/null 2>&1 || die "the tests fail before the refactoring"
base=$(git branch --show-current)
git switch -q -c "refactor/$(date +%Y%m%d-%H%M%S)" || die "no branch"
: > "$PIPELINE_LOG"

# 1. Plan: small steps, each of which keeps the tests passing.
stage plan "Plan this refactoring: $goal
A refactoring changes the structure of the code and not its
behavior. Split the work into at most five steps. After each step
the code must work and all tests must pass. A separate stage writes
tests that pin the current behavior before your first step, so do
not plan a step for tests. Do not write code yet." \
  "${READ[@]}" --max-turns 20 \
  --json-schema "$(cat "$here/refactor-plan-schema.json")"
plan=$STAGE_DATA
[ -n "$plan" ] || die "no plan"
jq -r '"Plan: \(.summary)", (.steps[] | "  \(.title)")' <<<"$plan"

# 2. Pin: tests that describe what the code does today.
stage pin "Before a refactoring, write tests that pin the current
behavior of these files: $(jq -r '.files | join(", ")' <<<"$plan").
Cover every exported function with normal and edge cases. The tests
describe what the code does now, even where that looks wrong.
Write test files only. Do not change the source. Run the tests." \
  "${EDIT[@]}"
if other_changed; then
  undo; die "the pin stage changed source files"
fi
$TEST_CMD >/dev/null 2>&1 ||
  { undo; die "the new tests do not pass on the unchanged code"; }
commit "test: pin behavior before refactoring" || say "no tests added"

# 3. Change: one step, one fresh run, one test run, one commit.
steps=$(jq '.steps | length' <<<"$plan")
for i in $(seq 0 $((steps - 1))); do
  title=$(jq -r ".steps[$i].title" <<<"$plan")
  stage "step-$((i + 1))" "Do this one refactoring step and nothing
else: $(jq -c ".steps[$i]" <<<"$plan")
The goal of the whole refactoring: $goal
Do not change behavior. Do not edit any test. Run the tests." \
    "${EDIT[@]}"
  if tests_changed; then
    undo; die "step $((i + 1)) edited tests. The step was undone."
  fi
  if ! $TEST_CMD >"$PIPELINE_DIR/test.log" 2>&1; then
    undo
    die "the tests fail after step $((i + 1)): $title." \
        "The step was undone. Earlier steps are committed."
  fi
  commit "refactor: $title" || say "step $((i + 1)) changed nothing"
done

# 4. Review: did the behavior stay the same?
# shellcheck disable=SC2086
git diff "$base"...HEAD -- . $not_tests >"$PIPELINE_DIR/change.diff"
STAGE_INPUT="$PIPELINE_DIR/change.diff" \
stage review "This diff claims to be a pure refactoring with this
goal: $goal
Compare the old and the new code. Does any input now lead to a
different result, error or side effect? Report only differences that
you confirmed by reading both versions." "${READ[@]}" --max-turns 20 \
  --json-schema "$(cat "$here/refactor-review-schema.json")"
review=$STAGE_DATA
jq -r '.summary, (.differences[] | "  DIFFERENT: \(.)")' <<<"$review"
pipeline_summary
git log --oneline "$base"..HEAD
if [ "$(jq -r '.behavior_changed' <<<"$review")" != "false" ]; then
  die "the review says the behavior changed. Look at the branch."
fi
say "Done on branch $(git branch --show-current). Merge it yourself."
