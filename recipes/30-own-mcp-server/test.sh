#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
flags=$(mktemp)
cp flags.json "$flags"
export FLAGS_FILE="$flags"
try() { python3 servers/try_server.py servers/flags_server.py "$@"; }

[ "$(try list | wc -l)" -eq 3 ] || fail "expected 3 tools"
[ "$(try call get_flag '{"name":"new_checkout"}' |
  jq -r .enabled)" = false ] || fail "get_flag"
try call get_flag '{"name":"nope"}' >/dev/null 2>&1 &&
  fail "unknown flag must be an error"
try call set_flag '{"name":"new_checkout","enabled":true,
  "note":"Provider is live"}' | grep -q "now on" || fail "set_flag"
[ "$(jq -r .new_checkout.enabled "$flags")" = true ] || fail "not saved"
try call set_flag '{"name":"Bad Name","enabled":true,"note":"x"}' \
  >/dev/null 2>&1 && fail "bad name accepted"
try call set_flag '{"name":"x","enabled":"yes","note":"x"}' \
  >/dev/null 2>&1 && fail "non-boolean accepted"

# Protocol details: a notification gets no answer, an unknown
# method gets a JSON-RPC error, and a bad line is skipped.
out=$(printf '%s\n' 'not json' \
  '{"jsonrpc":"2.0","method":"notifications/initialized"}' \
  '{"jsonrpc":"2.0","id":7,"method":"resources/list"}' \
  '{"jsonrpc":"2.0","id":8,"method":"ping"}' |
  python3 servers/flags_server.py)
[ "$(wc -l <<<"$out")" -eq 2 ] || fail "expected 2 replies: $out"
[ "$(sed -n 1p <<<"$out" | jq -r .error.code)" = -32601 ] ||
  fail "unknown method"
[ "$(sed -n 2p <<<"$out" | jq -c .result)" = "{}" ] || fail "ping"
unlink "$flags"
echo "PASS 30-own-mcp-server"
