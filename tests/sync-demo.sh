#!/usr/bin/env bash
# Copies demo/shop into the recipes that work on it. Files that a
# recipe changed on purpose are listed in its .demo-keep file.
cd "$(dirname "$0")/.." || exit 1
for recipe in "$@"; do
  for f in $(cd demo/shop && find . -type f | sed 's|^\./||'); do
    grep -qxF "$f" "$recipe/.demo-keep" 2>/dev/null && continue
    mkdir -p "$recipe/$(dirname "$f")"
    cp "demo/shop/$f" "$recipe/$f"
  done
done
