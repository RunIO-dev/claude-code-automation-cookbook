#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
bash ../../tests/check-skills.sh . || fail "skill file invalid"
s=.claude/skills/migration/scripts
export CLAUDE_PROJECT_DIR="$PWD"
[ "$(bash $s/next-migration.sh add_phone_to_users)" = \
  "migrations/003_add_phone_to_users.sql" ] || fail "next number wrong"
bash $s/next-migration.sh "Add Phone" 2>/dev/null && fail "bad name ok"

for f in migrations/*.sql; do
  bash $s/check-migration.sh "$f" >/dev/null || fail "$f should pass"
done
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
check() { # expected-rule-or-OK, file name, content
  printf '%b' "$3" > "$work/$2"
  out=$(bash $s/check-migration.sh "$work/$2" || true)
  grep -q "$1" <<<"$out" || fail "$2: expected '$1', got: $out"
}
down='\n-- down:\n-- ALTER TABLE users DROP COLUMN phone;\n'
check 'OK' 003_add_phone.sql "ALTER TABLE users ADD COLUMN phone TEXT;$down"
check 'rule 3' 004_a.sql \
  "ALTER TABLE users ADD COLUMN phone TEXT NOT NULL;$down"
check 'OK' 005_a.sql \
  "ALTER TABLE users ADD COLUMN phone TEXT NOT NULL DEFAULT '';$down"
check 'rule 4' 006_a.sql "ALTER TABLE orders ADD COLUMN fee REAL;$down"
check 'rule 6' 007_a.sql "ALTER TABLE users DROP COLUMN phone;$down"
check 'OK' 008_a.sql \
  "-- destructive: approved by Dana\nDROP TABLE coupons;$down"
check 'rule 6' 009_a.sql \
  "-- destructive: approved by <name>\nDROP TABLE coupons;$down"
check 'rule 7' 010_a.sql "ALTER TABLE users ADD COLUMN phone TEXT;\n"
check 'rule 7' 011_a.sql "ALTER TABLE users ADD COLUMN phone TEXT;\n-- down:\n"
check 'rule 1' AddPhone.sql "ALTER TABLE users ADD COLUMN phone TEXT;$down"
check 'rule 8' 012_a.sql \
  "ALTER TABLE orders ADD COLUMN coupon_id INTEGER REFERENCES coupons (id);$down"
check 'OK' 013_a.sql "ALTER TABLE orders ADD COLUMN coupon_id INTEGER REFERENCES coupons (id);\nCREATE INDEX idx_orders_coupon ON orders (coupon_id);$down"
printf 'x' > "$work/013_b.sql"
check 'rule 1' 013_c.sql "ALTER TABLE users ADD COLUMN phone TEXT;$down"
echo "PASS 20-skill-with-scripts"
