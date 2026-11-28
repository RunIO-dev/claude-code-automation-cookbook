#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
cmp -s servers/mcp_stdio.py ../30-own-mcp-server/servers/mcp_stdio.py ||
  fail "mcp_stdio.py differs from recipe 30"
try() { python3 servers/try_server.py servers/browser_server.py "$@"; }
[ "$(try list | wc -l)" -eq 2 ] || fail "expected 2 tools"

# Hosts outside the allowlist are refused before Chrome starts.
out=$(try call page_text '{"url":"https://example.com/"}' || true)
grep -q "only these hosts are allowed" <<<"$out" || fail "allowlist"
out=$(try call page_text '{"url":"file:///etc/passwd"}' || true)
grep -q "only these hosts are allowed" <<<"$out" || fail "file url"

browser=""
for c in google-chrome chromium chromium-browser chrome; do
  command -v "$c" >/dev/null 2>&1 && browser=$c && break
done
if [ -z "$browser" ]; then
  echo "PASS 28-browser-check (browser tools skipped: no Chrome)"
  exit 0
fi

port=$((20000 + RANDOM % 20000))
python3 -m http.server "$port" --directory site >/dev/null 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2>/dev/null' EXIT
sleep 1
shots=$(mktemp -d)
export CLAUDE_PROJECT_DIR="$shots"
url="http://localhost:$port/index.html"

out=$(try call page_text "{\"url\":\"$url\"}")
[ "$(jq -r .title <<<"$out")" = "Travel Mug" ] || fail "title: $out"
# The demo page has a planted bug: the price renders as $NaN.
jq -r .text <<<"$out" | grep -q 'NaN' || fail "expected the planted bug"
jq -r .text <<<"$out" | grep -q '3 in stock' || fail "script did not run"

path=$(try call screenshot "{\"url\":\"$url\",\"width\":800}")
[ -s "$path" ] || fail "no screenshot file"
[ "$(head -c 4 "$path" | tail -c 3)" = "PNG" ] || fail "not a PNG"
unlink "$path"
rmdir "$shots/.screenshots" "$shots"
echo "PASS 28-browser-check"
