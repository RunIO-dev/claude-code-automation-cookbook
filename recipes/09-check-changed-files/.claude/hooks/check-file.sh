#!/usr/bin/env bash
# PostToolUse hook for Edit and Write: checks the one file that was
# just written and hands any errors back to Claude.
# It uses the project's linter when one is installed and falls back
# to the syntax check that ships with the language.
file=$(jq -r '.tool_input.file_path // empty')
[ -f "$file" ] || exit 0
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0
has() { command -v "$1" >/dev/null 2>&1; }

# node --check reads a .js file as CommonJS first. On Node 22 a
# syntax error in a .js file that uses import or export then goes
# unreported, so such files are checked as modules through stdin.
check_js() {
  case "$1" in *.jsx|*.ts|*.tsx) return 0 ;; esac
  if [[ "$1" == *.js ]] && grep -qE '^(import|export)[ {]' "$1"; then
    node --input-type=module --check < "$1"
  else
    node --check "$1"
  fi
}

case "$file" in
  *.js|*.mjs|*.cjs|*.jsx|*.ts|*.tsx)
    if [ -x node_modules/.bin/eslint ]; then
      out=$(node_modules/.bin/eslint --no-warn-ignored "$file" 2>&1)
    else out=$(check_js "$file" 2>&1); fi ;;
  *.php)
    out=$(php -l "$file" 2>&1) ;;
  *.py)
    if has ruff; then out=$(ruff check --quiet "$file" 2>&1)
    else out=$(python3 -m py_compile "$file" 2>&1); fi ;;
  *.sh|*.bash)
    if has shellcheck; then out=$(shellcheck "$file" 2>&1)
    else out=$(bash -n "$file" 2>&1); fi ;;
  *.json)
    out=$(jq empty "$file" 2>&1) ;;
  *) exit 0 ;;
esac
[ $? -eq 0 ] && exit 0

jq -n --arg f "$file" --arg out "$(head -c 3000 <<<"$out")" '{
  decision: "block",
  reason: ("The check for " + $f + " failed. Fix the file.\n" + $out)
}'
