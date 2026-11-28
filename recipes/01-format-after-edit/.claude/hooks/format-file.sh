#!/usr/bin/env bash
# PostToolUse hook: format the file Claude just wrote or edited.
# Picks the formatter by file extension and uses the project's own copy
# (node_modules, vendor) before anything installed globally.
# Never blocks: a missing or failing formatter must not stop the work.

input=$(cat)
file=$(jq -r '.tool_input.file_path // empty' <<<"$input")
[ -n "$file" ] && [ -f "$file" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-$PWD}"
before=$(cksum <"$file")

# Run the first formatter that exists; print nothing on stdout.
try() {
  local bin=$1
  shift
  if [ -x "$root/$bin" ]; then
    "$root/$bin" "$@" >/dev/null 2>&1
    return 0
  elif command -v "$bin" >/dev/null 2>&1; then
    "$bin" "$@" >/dev/null 2>&1
    return 0
  fi
  return 1
}

case "$file" in
  *.js | *.jsx | *.ts | *.tsx | *.vue | *.css | *.scss | \
    *.json | *.md | *.yml | *.yaml)
    try node_modules/.bin/prettier --write --ignore-unknown "$file" ||
      try prettier --write --ignore-unknown "$file"
    ;;
  *.php)
    try vendor/bin/pint "$file" ||
      try vendor/bin/php-cs-fixer fix --quiet "$file"
    ;;
  *.py)
    try ruff format "$file" || try black --quiet "$file"
    ;;
  *.go)
    try gofmt -w "$file"
    ;;
esac

# Tell Claude when the file on disk no longer matches what it wrote.
if [ "$before" != "$(cksum <"$file")" ]; then
  msg="The formatter rewrote $file."
  msg="$msg Its contents now differ from what you wrote."
  jq -n --arg msg "$msg" '{
    hookSpecificOutput: {
      hookEventName: "PostToolUse",
      additionalContext: $msg
    }
  }'
fi
exit 0
