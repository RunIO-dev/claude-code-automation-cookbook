#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
hook="$PWD/.claude/hooks/notify.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

# Fake notify-send and curl that record their arguments.
mkdir "$work/bin"
for tool in notify-send curl; do
  printf '#!/bin/sh\nprintf "%%s|" "$@" >> "%s/%s.log"\n' \
    "$work" "$tool" > "$work/bin/$tool"
  chmod +x "$work/bin/$tool"
done
export PATH="$work/bin:$PATH" CLAUDE_PROJECT_DIR=/srv/shop
unset NTFY_TOPIC

jq -n '{notification_type:"permission_prompt",
        message:"Claude needs your permission to use Bash"}' | bash "$hook"
grep -q 'Claude needs approval (shop)|Claude needs your permission' \
  "$work/notify-send.log" || fail "permission notification wrong"
[ ! -e "$work/curl.log" ] || fail "curl called without NTFY_TOPIC"

jq -n '{notification_type:"idle_prompt",message:"Waiting for input"}' |
  NTFY_TOPIC=my-topic bash "$hook"
grep -q 'Claude is done (shop)' "$work/notify-send.log" ||
  fail "idle notification wrong"
grep -q 'https://ntfy.sh/my-topic' "$work/curl.log" ||
  fail "ntfy not called"

echo '{}' | bash "$hook" || fail "empty input must not fail"
echo "PASS 06-notify-when-waiting"
