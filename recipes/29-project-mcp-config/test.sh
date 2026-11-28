#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
for f in mcp_stdio.py flags_server.py; do
  cmp -s servers/$f ../30-own-mcp-server/servers/$f ||
    fail "$f differs from recipe 30"
done
cmp -s servers/sqlite_readonly.py \
  ../26-database-read-only/servers/sqlite_readonly.py ||
  fail "sqlite_readonly.py differs from recipe 26"
jq empty .mcp.json .claude/settings.json || fail "invalid JSON"
# Every server the settings enable must be defined in .mcp.json,
# and no secret may be written into the shared file.
for name in $(jq -r '.enabledMcpjsonServers[]' .claude/settings.json)
do jq -e --arg n "$name" '.mcpServers[$n]' .mcp.json >/dev/null ||
  fail "$name is enabled but not defined"; done
grep -Eiq '(token|password|secret|key)" *: *"[^$]' .mcp.json &&
  fail "a literal credential is in .mcp.json"
# Every script the file names must exist.
for path in $(jq -r '.mcpServers[].args[]' .mcp.json); do
  script=${path//\$\{CLAUDE_PROJECT_DIR:-.\}/.}
  [ -f "$script" ] || fail "missing server script: $script"
done
echo "PASS 29-project-mcp-config"
