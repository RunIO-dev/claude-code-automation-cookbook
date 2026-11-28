# Migration rules

1. One change per file. The file name is `NNN_snake_case.sql` with
   the next free number.
2. Never edit a migration that is already in the main branch. Write
   a new one.
3. A new column on an existing table is either nullable or has a
   `DEFAULT`. A `NOT NULL` column without a default fails on a table
   that already has rows.
4. Money is stored as an integer number of cents in a column whose
   name ends in `_cents`. No `REAL`, `FLOAT` or `DECIMAL` for money.
5. Timestamps are `TEXT` in ISO 8601, in UTC, in columns ending in
   `_at`.
6. Dropping a table or a column needs a line
   `-- destructive: approved by <name>` above the statement. Ask the
   user for the name. Do not invent one.
7. Every file ends with a `-- down:` section that lists, as
   comments, the statements that undo the change.
8. Add an index for every new foreign key column.
