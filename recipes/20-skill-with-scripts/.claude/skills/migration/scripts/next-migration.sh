#!/usr/bin/env bash
# Prints the path for the next migration: migrations/NNN_<name>.sql
name=${1:?usage: next-migration.sh <snake_case_name>}
dir="${CLAUDE_PROJECT_DIR:-.}/migrations"
if ! [[ "$name" =~ ^[a-z][a-z0-9_]*$ ]]; then
  echo "name must be snake_case: $name" >&2; exit 1
fi
last=$(ls "$dir" 2>/dev/null | grep -oE '^[0-9]{3}' | sort | tail -n 1)
printf 'migrations/%03d_%s.sql\n' $((10#${last:-0} + 1)) "$name"
