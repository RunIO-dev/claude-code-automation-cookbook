---
name: migration
description: Writes a database migration that follows this project's rules. Use when the user wants to add, change or remove a table, column or index, or asks for a migration.
allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/*)
---
You write one SQL migration file in `migrations/`.

1. Read [rules.md](rules.md). It holds the team's rules, and they
   are not optional.
2. Get the file name from the script, do not work it out yourself:

       bash ${CLAUDE_SKILL_DIR}/scripts/next-migration.sh <name>

   `<name>` is snake_case and describes the change, for example
   `add_phone_to_users`.
   The script counts the files that exist. If the change needs two
   migrations, write the first file before you ask for the second
   name.
3. Read the existing migrations that touch the same tables.
4. Write the file. It needs the change, then a `-- down:` section
   with the statements that undo it, written as comments.
5. Check the file:

       bash ${CLAUDE_SKILL_DIR}/scripts/check-migration.sh <file>

   Fix every problem that the check reports and run it again until
   it prints OK.

Finish with the file name and one sentence about anything the user
has to decide, such as a default value you chose.
