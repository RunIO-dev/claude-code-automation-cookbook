#!/usr/bin/env bash
# Checks the hook configuration of a project for the mistakes that
# make a hook silently do nothing.
# Usage: .claude/hooks/hook-doctor.sh [settings-file ...]
EVENTS=" SessionStart Setup InstructionsLoaded UserPromptSubmit
 UserPromptExpansion PreSkillShellCommand MessageDisplay PreToolUse
 PermissionRequest PostToolUse PostToolUseFailure PostToolBatch
 PermissionDenied Notification SubagentStart SubagentStop TaskCreated
 TaskCompleted Stop StopFailure TeammateIdle ConfigChange CwdChanged
 DirectoryAdded FileChanged WorktreeCreate WorktreeRemove PreCompact
 PostCompact PreModelSwitch PostModelSwitch SessionEnd Elicitation
 ElicitationResult "
EVENTS=" $(echo $EVENTS) "
TOOLS="Bash|Edit|Write|Read|Glob|Grep|NotebookEdit|WebFetch|WebSearch"
root="${CLAUDE_PROJECT_DIR:-$PWD}"
problems=0
problem() { echo "  PROBLEM: $1"; problems=$((problems + 1)); }

[ $# -gt 0 ] || set -- "$root/.claude/settings.json" \
  "$root/.claude/settings.local.json" "$HOME/.claude/settings.json"

for file in "$@"; do
  [ -f "$file" ] || continue
  echo "$file"
  if ! err=$(jq empty "$file" 2>&1); then
    problem "not valid JSON: $err"; continue
  fi
  for event in $(jq -r '.hooks // {} | keys[]' "$file"); do
    case "$EVENTS" in *" $event "*) ;; *)
      problem "unknown event '$event' (names are case-sensitive)" ;;
    esac
    jq -e --arg e "$event" '.hooks[$e] | type == "array"
      and all(.[]; (.hooks | type) == "array")' "$file" >/dev/null ||
      problem "$event: each entry needs a \"hooks\" array"
  done
  while IFS= read -r matcher; do
    if grep -qiwE "$TOOLS" <<<"$matcher" &&
       ! grep -qwE "$TOOLS" <<<"$matcher"; then
      problem "matcher '$matcher': tool names start with a capital"
    fi
  done < <(jq -r '.hooks // {} | .[]? | .[]? | .matcher? // empty' \
    "$file" 2>/dev/null)
  while IFS= read -r command; do
    script=$(sed -E 's/"//g; s/[[:space:]].*//' <<<"$command")
    script=${script//\$CLAUDE_PROJECT_DIR/$root}
    script=${script//\$\{CLAUDE_PROJECT_DIR\}/$root}
    case "$script" in */*) ;; *) continue ;; esac
    if [ ! -e "$script" ]; then problem "script not found: $script"
    elif [ ! -x "$script" ]; then
      problem "not executable: $script (run chmod +x)"
    fi
  done < <(jq -r '.hooks // {} | .[]? | .[]? | .hooks[]?
    | select(.type == "command") | .command' "$file" 2>/dev/null)
done

if [ "$problems" -eq 0 ]; then echo "No problems found."; exit 0; fi
echo "$problems problem(s) found."; exit 1
