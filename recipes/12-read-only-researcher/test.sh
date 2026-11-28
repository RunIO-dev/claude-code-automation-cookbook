#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-agents.sh . || fail "agent file invalid"
node --test >/dev/null 2>&1 || fail "demo project tests fail"
echo "PASS 12-read-only-researcher"
