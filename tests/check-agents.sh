#!/usr/bin/env bash
# Validates the subagent files of a recipe without starting Claude
# Code: frontmatter present, required fields set, no unknown field
# names, known tool names, and a system prompt below the frontmatter.
# Usage: tests/check-agents.sh <recipe-dir>
FIELDS="name description tools disallowedTools model permissionMode
 maxTurns autoCompactWindow skills mcpServers hooks memory background
 omitClaudeMd effort isolation color initialPrompt experimental"
TOOLS="Read Grep Glob Edit Write Bash NotebookEdit WebFetch WebSearch
 Agent Skill"
status=0
bad() { echo "  $1"; status=1; }
shopt -s nullglob
files=("$1"/.claude/agents/*.md "$1"/agents/*.md)
[ ${#files[@]} -gt 0 ] || { echo "no agent files in $1"; exit 1; }
for file in "${files[@]}"; do
  [ "$(head -n 1 "$file")" = "---" ] || { bad "$file: no frontmatter"
    continue; }
  front=$(awk 'NR > 1 && /^---$/ { exit } NR > 1' "$file")
  body=$(awk 'f >= 2; /^---$/ { f++ }' "$file")
  for key in name description; do
    grep -qE "^$key: *[^ ]" <<<"$front" || bad "$file: missing $key"
  done
  while IFS= read -r key; do
    case " $(echo $FIELDS) " in *" $key "*) ;; *)
      bad "$file: unknown field '$key'" ;; esac
  done < <(sed -n 's/^\([A-Za-z]*\):.*/\1/p' <<<"$front")
  tools=$(sed -n 's/^\(tools\|disallowedTools\): *//p' <<<"$front")
  for tool in ${tools//,/ }; do
    case "$tool" in mcp__*) continue ;; esac
    case " $(echo $TOOLS) " in *" ${tool%%(*} "*) ;; *)
      bad "$file: unknown tool '$tool'" ;; esac
  done
  name=$(sed -n 's/^name: *//p' <<<"$front")
  [[ "$name" =~ ^[a-z0-9-]+$ ]] || bad "$file: name '$name'"
  [ "$(wc -w <<<"$body")" -ge 20 ] ||
    bad "$file: system prompt too short"
done
exit $status
