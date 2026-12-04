#!/usr/bin/env bash
# Feeds the hook the JSON Claude Code would send and checks the result.
set -euo pipefail
cd "$(dirname "$0")"
export CLAUDE_PROJECT_DIR="$PWD"
hook=.claude/hooks/format-file.sh
[ -x node_modules/.bin/prettier ] || npm install --silent --no-audit --no-fund

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fail() { echo "FAIL: $1"; exit 1; }

# 1. An unformatted file is rewritten and Claude is told about it.
printf "const a = {x:1,y:2}\nconsole.log( 'hi' )\n" >"$tmp/messy.js"
out=$(jq -n --arg f "$tmp/messy.js" '{hook_event_name:"PostToolUse",tool_name:"Write",tool_input:{file_path:$f}}' | bash $hook)
grep -q 'console.log("hi");' "$tmp/messy.js" || fail "file was not formatted"
jq -e '.hookSpecificOutput.additionalContext | test("formatter rewrote")' <<<"$out" >/dev/null || fail "no context for Claude"

# 2. A file that is already formatted produces no output.
out=$(jq -n --arg f "$tmp/messy.js" '{tool_input:{file_path:$f}}' | bash $hook)
[ -z "$out" ] || fail "output for an unchanged file"

# 3. An unknown extension and a missing file both exit 0 silently.
echo "x" >"$tmp/notes.xyz"
jq -n --arg f "$tmp/notes.xyz" '{tool_input:{file_path:$f}}' | bash $hook
jq -n '{tool_input:{file_path:"/nonexistent/file.js"}}' | bash $hook
echo '{}' | bash $hook

# 4. The Stop variant: format what changed during the session, and
#    leave alone what was already changed before it started.
repo="$tmp/repo"
mkdir -p "$repo/src"
cp -r .claude "$repo/"
ln -s "$PWD/node_modules" "$repo/node_modules"
messy='export const sum=(a,b)=>{return a+b}'
(
  cd "$repo"
  export CLAUDE_PROJECT_DIR="$PWD"
  git init -q .
  echo node_modules >.git/info/exclude
  echo "$messy" >src/wip.js
  echo "$messy" >src/old-name.js
  git add -A
  git -c user.name=test -c user.email=test@example.com commit -qm init
  # Before the session: one file in progress and one staged rename.
  echo "export const wip=(a)=>{return a}" >src/wip.js
  git mv src/old-name.js src/new-name.js
  bash .claude/hooks/remember-changed.sh
  [ -s .git/format-baseline ] || fail "no baseline written"
  # During the session: two files appear through the shell.
  echo "$messy" >src/sum.js
  echo "$messy" >"src/with space.js"
  bash .claude/hooks/format-changed.sh
  grep -q 'return a + b;' src/sum.js || fail "new file not formatted"
  grep -q 'return a + b;' "src/with space.js" ||
    fail "file with a space not formatted"
  grep -q 'wip=(a)=>' src/wip.js || fail "work in progress was reformatted"
  grep -q 'sum=(a,b)=>' src/new-name.js ||
    fail "file renamed before the session was reformatted"
  # Without a baseline, a renamed file is formatted under its new name
  # and the old path is not taken for a file.
  rm .git/format-baseline
  out=$(bash -x .claude/hooks/format-changed.sh 2>&1 | grep -c '^+ file=')
  [ "$out" -eq 4 ] || fail "expected 4 entries, got $out"
  grep -q 'return a + b;' src/new-name.js || fail "renamed file not formatted"
) || exit 1
# Outside a git repository both scripts exit 0 silently.
(cd "$tmp" && CLAUDE_PROJECT_DIR="$tmp" bash "$OLDPWD/.claude/hooks/remember-changed.sh")
(cd "$tmp" && CLAUDE_PROJECT_DIR="$tmp" bash "$OLDPWD/.claude/hooks/format-changed.sh")
jq empty .claude/settings.with-stop-hook.json || fail "variant settings invalid"

echo "PASS 01-format-after-edit"
