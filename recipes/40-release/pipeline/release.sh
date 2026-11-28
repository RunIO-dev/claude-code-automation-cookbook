#!/usr/bin/env bash
# A release with a final check: preflight, release notes from the
# commits, version, changelog, tests, GO or NO-GO, commit and tag.
# Usage: pipeline/release.sh [auto|patch|minor|major]
# Everything stays local. You push the tag yourself.
set -u
want=${1:-auto}
here=$(cd "$(dirname "$0")" && pwd)
source "$here/stage.sh"
TEST_CMD="${PIPELINE_TEST_CMD:-node --test}"
MAIN="${PIPELINE_MAIN:-main}"
READ=(--tools Read,Grep,Glob --permission-mode dontAsk)
rank() { case $1 in patch) echo 0;; minor) echo 1;; major) echo 2;;
  *) die "unknown release type: $1";; esac; }
# Take back the changelog and the version, also a new CHANGELOG.md.
undo() { git reset -q --hard; git clean -qf -- CHANGELOG.md; }

# 1. Preflight. Plain checks, no model.
say "preflight"
[ "$want" = auto ] || rank "$want" >/dev/null
[ -z "$(git status --porcelain)" ] ||
  die "the working tree is not clean"
[ "$(git branch --show-current)" = "$MAIN" ] ||
  die "releases are made from $MAIN"
last=$(git describe --tags --abbrev=0 --match 'v*' 2>/dev/null) ||
  die "no earlier tag like v1.0.0. Tag the first release by hand."
[ -n "$(git log --oneline "$last"..HEAD)" ] ||
  die "there are no commits since $last"
old=$(jq -r '.version' package.json)
[ "v$old" = "$last" ] ||
  die "package.json says $old, but the last tag is $last"
$TEST_CMD >/dev/null 2>&1 || die "the tests fail"
echo "last release $last, $(git rev-list --count "$last"..HEAD)" \
  "commits since then"
: > "$PIPELINE_LOG"

# 2. Notes. The model reads the commits and proposes the release.
{
  echo "Commits since $last, oldest first:"
  git log --reverse --format='--- %h %s%n%b' --stat "$last"..HEAD
  echo "The complete diff:"
  git diff "$last"..HEAD
} > "$PIPELINE_DIR/commits.txt"
STAGE_INPUT="$PIPELINE_DIR/commits.txt" \
stage notes "Write the release notes for the commits in the input.
The readers use this software and do not read its code. Describe what
changes for them. Leave out commits that change nothing for them,
such as refactoring, tests and tooling. Judge by the diff and not by
the commit message: a commit named 'fix' that changes what callers
get is a change, and it is breaking when existing callers can fail." \
  "${READ[@]}" --max-turns 15 \
  --json-schema "$(cat "$here/release-notes-schema.json")"
notes=$STAGE_DATA
[ -n "$notes" ] || die "the notes stage returned no notes"
suggested=$(jq -r '.bump' <<<"$notes")
echo "suggested: $suggested ($(jq -r '.reason' <<<"$notes"))"

# 3. Version. The script does the arithmetic, not the model.
[ "$want" = auto ] && want=$suggested
[ "$(rank "$want")" -ge "$(rank "$suggested")" ] ||
  die "you asked for $want, the commits look like $suggested." \
      "Run again with $suggested or with auto."
IFS=. read -r major minor patch <<<"$old"
case $want in
  major) new="$((major + 1)).0.0" ;;
  minor) new="$major.$((minor + 1)).0" ;;
  patch) new="$major.$minor.$((patch + 1))" ;;
esac
git rev-parse -q --verify "refs/tags/v$new" >/dev/null &&
  die "the tag v$new exists already"

# 4. Write. Changelog entry and version, both by the script.
say "write v$new"
jq -r --arg v "$new" --arg d "$(date +%F)" '
  def part(name; lines):
    if (lines | length) > 0
    then "", "### \(name)", (lines[] | "- \(.)") else empty end;
  "## [\($v)] - \($d)",
  part("Breaking"; .breaking), part("Added"; .added),
  part("Changed"; .changed), part("Fixed"; .fixed), ""' \
  <<<"$notes" > "$PIPELINE_DIR/entry.md"
[ -f CHANGELOG.md ] || printf '# Changelog\n\n' > CHANGELOG.md
awk -v entry="$PIPELINE_DIR/entry.md" '
  function put() { while ((getline l < entry) > 0) print l; done = 1 }
  /^## / && !done { put() }
  { print }
  END { if (!done) put() }' CHANGELOG.md > "$PIPELINE_DIR/changelog"
cp "$PIPELINE_DIR/changelog" CHANGELOG.md
jq --arg v "$new" '.version = $v' package.json \
  > "$PIPELINE_DIR/package.json"
cp "$PIPELINE_DIR/package.json" package.json
cat "$PIPELINE_DIR/entry.md"
$TEST_CMD >/dev/null 2>&1 || { undo; die "the tests fail"; }

# 5. Check. A fresh run compares the entry with the commits.
{
  echo "Release v$new, the release before it was $last."
  echo "The changelog entry:"; cat "$PIPELINE_DIR/entry.md"
  cat "$PIPELINE_DIR/commits.txt"
} > "$PIPELINE_DIR/check.txt"
STAGE_INPUT="$PIPELINE_DIR/check.txt" \
stage check "You are the last check before a release. The input has
the new version, the changelog entry and the commits. Say no when
the entry claims something the commits do not do, when it leaves out
a change that users will notice, or when the version is too small
for the changes: a breaking change needs a major version, new
behavior needs at least a minor one. Wording, style and a sentence
that is true in the normal case but skips a corner case are not
problems." "${READ[@]}" --max-turns 15 \
  --json-schema "$(cat "$here/release-check-schema.json")"
check=$STAGE_DATA
pipeline_summary
if [ "$(jq -r '.go' <<<"$check")" != "true" ]; then
  undo
  jq -r '.problems[] | "  NO-GO: \(.)"' <<<"$check"
  die "the check said no. Nothing was committed or tagged."
fi

# 6. Commit and tag, locally.
git add CHANGELOG.md package.json
git -c user.name="${GIT_AUTHOR_NAME:-pipeline}" \
    -c user.email="${GIT_AUTHOR_EMAIL:-pipeline@localhost}" \
    commit -q -m "release: v$new"
git -c user.name="${GIT_AUTHOR_NAME:-pipeline}" \
    -c user.email="${GIT_AUTHOR_EMAIL:-pipeline@localhost}" \
    tag -a "v$new" -F "$PIPELINE_DIR/entry.md" --cleanup=verbatim
say "GO: v$new is committed and tagged. To publish it:"
echo "  git push origin $MAIN v$new"
echo "  gh release create v$new --notes-file $PIPELINE_DIR/entry.md"
