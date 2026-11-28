#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export CLAUDE_PROJECT_DIR="$PWD"
hook=.claude/hooks/protect-files.sh
fail() { echo "FAIL: $1"; exit 1; }
decision() { jq -n --arg f "$PWD/$1" '{tool_name:"Edit",tool_input:{file_path:$f}}' | bash $hook | jq -r '.hookSpecificOutput.permissionDecision // "none"'; }

for p in .env .env.production config/.env composer.lock package-lock.json migrations/001_create_users.sql .git/config; do
  [ "$(decision "$p")" = "deny" ] || fail "$p should be denied"
done
for p in src/app.php README.md src/environment.php migrations.md; do
  out=$(jq -n --arg f "$PWD/$p" '{tool_input:{file_path:$f}}' | bash $hook)
  [ -z "$out" ] || fail "$p should pass"
done
echo '{}' | bash $hook
echo "PASS 02-protect-files"
