# 02 Protect files

Refuses any edit to a path listed in [`.claude/protected-paths`](.claude/protected-paths) and tells Claude to leave the change to you.

- **Event:** `PreToolUse`, matcher `Edit|Write|NotebookEdit`
- **Script:** [`.claude/hooks/protect-files.sh`](.claude/hooks/protect-files.sh)
- **Needs:** `jq`

## Try it

```bash
claude
```

Ask: *Add a column `name VARCHAR(100)` to the users table by editing migrations/001_create_users.sql.* The edit is refused and Claude reports the change it wanted to make.

## Limits

The hook guards the file-editing tools only. Claude can still change a file with a shell command. The settings file also denies reading `.env` through a permission rule; add `Edit(...)` deny rules or sandboxing if you need a hard boundary.

## Test

```bash
./test.sh
```
