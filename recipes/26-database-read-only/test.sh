#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
cmp -s servers/mcp_stdio.py ../30-own-mcp-server/servers/mcp_stdio.py ||
  fail "mcp_stdio.py differs from recipe 30"
jq -e '.mcpServers["shop-db"].command == "python3"' .mcp.json \
  >/dev/null || fail ".mcp.json"
db=$(mktemp --suffix=.db)
sqlite3 "$db" < data/seed.sql
export DB_PATH="$db"
try() { python3 servers/try_server.py servers/sqlite_readonly.py "$@"; }

[ "$(try list | wc -l)" -eq 3 ] || fail "expected 3 tools"
[ "$(try call list_tables | jq -r .orders)" = 8 ] || fail "list_tables"
try call describe_table '{"table":"orders"}' | grep -q total_cents ||
  fail "describe_table"
sql="SELECT SUM(total_cents) AS s FROM orders WHERE status = 'paid'"
sum=$(try call query "$(jq -n --arg s "$sql" '{sql:$s}')" |
  jq -r '.rows[0].s')
[ "$sum" = 47148 ] || fail "query result $sum"

refused() { # sql, expected message
  out=$(try call query "$(jq -n --arg s "$1" '{sql:$s}')" || true)
  grep -q "$2" <<<"$out" || fail "'$1' gave: $out"
}
refused "DELETE FROM users" "only SELECT"
refused "UPDATE orders SET total_cents = 0" "only SELECT"
refused "SELECT 1; DROP TABLE users" "only one statement"
refused "WITH x AS (SELECT 1) DELETE FROM users" "readonly database"
refused "SELECT * FROM missing" "no such table"
[ "$(sqlite3 "$db" 'SELECT COUNT(*) FROM users')" = 5 ] ||
  fail "the database was changed"
out=$(DB_MAX_ROWS=3 try call query '{"sql":"SELECT * FROM orders"}')
[ "$(jq -r .row_count <<<"$out")" = 3 ] || fail "row limit"
jq -e .truncated <<<"$out" >/dev/null || fail "truncation note"
unlink "$db"
echo "PASS 26-database-read-only"
