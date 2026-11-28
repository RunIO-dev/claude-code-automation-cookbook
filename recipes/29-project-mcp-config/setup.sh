#!/usr/bin/env bash
# One-time setup for a new clone: builds the demo database.
cd "$(dirname "$0")" || exit 1
[ -f data/shop.db ] && { echo "data/shop.db already exists"; exit 0; }
sqlite3 data/shop.db < data/seed.sql && echo "Created data/shop.db"
