#!/usr/bin/env bash
# Notification hook: tells you that Claude Code is waiting.
# Desktop: notify-send (Linux) or osascript (macOS).
# Phone: set NTFY_TOPIC to a topic name you chose on ntfy.sh.
input=$(cat)
message=$(jq -r '.message // "Claude Code is waiting"' <<<"$input")
kind=$(jq -r '.notification_type // empty' <<<"$input")
project=$(basename "${CLAUDE_PROJECT_DIR:-$PWD}")

case "$kind" in
  permission_prompt) title="Claude needs approval ($project)" ;;
  idle_prompt)       title="Claude is done ($project)" ;;
  *)                 title="Claude Code ($project)" ;;
esac

if command -v notify-send >/dev/null 2>&1; then
  notify-send "$title" "$message"
elif command -v osascript >/dev/null 2>&1; then
  osascript -e 'on run argv' \
    -e 'display notification (item 2 of argv) ¬' \
    -e '  with title (item 1 of argv)' \
    -e 'end run' "$title" "$message"
fi

if [ -n "${NTFY_TOPIC:-}" ] && command -v curl >/dev/null 2>&1; then
  curl -s -m 5 -H "Title: $title" -d "$message" \
    "${NTFY_SERVER:-https://ntfy.sh}/$NTFY_TOPIC" >/dev/null
fi
exit 0
