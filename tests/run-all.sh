#!/usr/bin/env bash
# Runs every recipe's test.sh and reports the ones that fail.
cd "$(dirname "$0")/.." || exit 1
failed=0
for t in recipes/*/test.sh; do
  bash "$t" || failed=$((failed + 1))
done
[ "$failed" -eq 0 ] || { echo "$failed recipe(s) failed"; exit 1; }
echo "All recipes passed"
