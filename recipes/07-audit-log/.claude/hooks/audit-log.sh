#!/usr/bin/env bash
# PostToolUse and PostToolUseFailure hook: appends one JSON line per
# tool call to .claude/audit/YYYY-MM-DD.jsonl.
dir="${CLAUDE_PROJECT_DIR:-.}/.claude/audit"
mkdir -p "$dir" || exit 0

jq -c --arg time "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '
  (.hook_event_name != "PostToolUseFailure") as $ok
  | {
      time: $time,
      session: ((.session_id // "")[0:8]),
      tool: .tool_name,
      ok: $ok,
      target: ((.tool_input // {})
        | (.command // .file_path // .pattern // .url // .query
           // .description // "")
        | tostring | .[0:300]),
      ms: .duration_ms
    }
    + (if $ok then {} else {error: ((.error // "")[0:200])} end)
' >> "$dir/$(date -u +%Y-%m-%d).jsonl" 2>/dev/null
exit 0
