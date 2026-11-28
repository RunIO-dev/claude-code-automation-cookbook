#!/usr/bin/env bash
# Checks one migration file against the rules that a script can
# check. Prints OK, or one line per problem, and exits 1.
file=${1:?usage: check-migration.sh <file>}
[ -f "$file" ] || { echo "not found: $file"; exit 1; }
base=$(basename "$file")
dir=$(dirname "$file")
problems=0
problem() { echo "PROBLEM (rule $1): $2"; problems=$((problems + 1)); }
# The statements above the down section, without comment lines.
up=$(sed '/^-- down:/,$d' "$file" | grep -v '^[[:space:]]*--')
has() { grep -qiE "$1" <<<"$up"; }

[[ "$base" =~ ^[0-9]{3}_[a-z][a-z0-9_]*\.sql$ ]] ||
  problem 1 "file name must be NNN_snake_case.sql"
number=${base:0:3}
[ "$(ls "$dir" | grep -c "^$number")" -le 1 ] ||
  problem 1 "number $number is used by another migration"

S='[[:space:]]+'
if has "ADD$S(COLUMN$S)?[a-z_]+.*NOT${S}NULL" &&
   ! has "ADD.*NOT${S}NULL.*DEFAULT|ADD.*DEFAULT.*NOT${S}NULL"
then problem 3 "new NOT NULL column needs a DEFAULT"; fi

MONEY='(price|total|amount|cost|fee)[a-z_]*'
has "$MONEY$S(REAL|FLOAT|DECIMAL|NUMERIC|DOUBLE)" &&
  problem 4 "money must be INTEGER cents in a *_cents column"

if has 'DROP[[:space:]]+(TABLE|COLUMN)' &&
   ! sed '/^-- down:/,$d' "$file" |
     grep -qE '^-- destructive: approved by [^<[:space:]]'
then problem 6 "DROP needs '-- destructive: approved by <name>'"; fi

grep -q '^-- down:' "$file" || problem 7 "missing '-- down:' section"
if grep -q '^-- down:' "$file" &&
   [ -z "$(sed '1,/^-- down:/d' "$file" | grep -E '^-- *[A-Za-z]')" ]
then problem 7 "the down section is empty"; fi

if has 'REFERENCES' && ! has "CREATE$S(UNIQUE$S)?INDEX"
then
  has "CREATE${S}TABLE" ||
    problem 8 "new foreign key column needs an index"
fi

[ "$problems" -eq 0 ] && { echo "OK $base"; exit 0; }
exit 1
