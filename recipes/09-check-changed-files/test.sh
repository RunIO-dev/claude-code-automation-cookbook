#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
hook="$PWD/.claude/hooks/check-file.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
export CLAUDE_PROJECT_DIR="$work"
run() { jq -n --arg f "$1" '{tool_input:{file_path:$f}}' | bash "$hook"; }
good() { [ -z "$(run "$1")" ] || fail "$1 should pass"; }
bad() {
  run "$1" | jq -e '.decision == "block" and (.reason | length > 20)' \
    >/dev/null || fail "$1 should be reported"
}

printf 'export const a = 1;\n' > "$work/ok.mjs"
printf 'export const a = ;\n' > "$work/bad.mjs"
printf '{"a": 1}\n' > "$work/ok.json"
printf '{"a": 1,}\n' > "$work/bad.json"
# ShellCheck, where installed, also wants the first line.
printf '#!/bin/sh\necho "hi"\n' > "$work/ok.sh"
printf '#!/bin/sh\nif true; then\n' > "$work/bad.sh"
printf 'export const a = 1;\n' > "$work/esm-ok.js"
printf 'export const a = (1;\n' > "$work/esm-bad.js"
printf 'const a = (1;\n' > "$work/cjs-bad.js"
good "$work/esm-ok.js"; bad "$work/esm-bad.js"; bad "$work/cjs-bad.js"
printf 'const a: number = 1;\n' > "$work/skip.ts"
good "$work/skip.ts"
good "$work/ok.mjs";  bad "$work/bad.mjs"
good "$work/ok.json"; bad "$work/bad.json"
good "$work/ok.sh";   bad "$work/bad.sh"
if command -v php >/dev/null; then
  printf '<?php echo 1;\n' > "$work/ok.php"
  printf '<?php echo 1\n' > "$work/bad.php"
  good "$work/ok.php"; bad "$work/bad.php"
fi
if command -v python3 >/dev/null; then
  printf 'x = 1\n' > "$work/ok.py"
  printf 'def f(:\n' > "$work/bad.py"
  good "$work/ok.py"; bad "$work/bad.py"
fi
printf 'anything' > "$work/notes.txt"
good "$work/notes.txt"
good "$work/missing.js"
echo "PASS 09-check-changed-files"
