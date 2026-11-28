# 09 Check changed files

Checks each file right after Claude writes it and hands errors back to Claude. Uses ESLint, Ruff or ShellCheck when the project has them, and falls back to the syntax check built into Node, PHP, Python, Bash and `jq`.

- **Event:** `PostToolUse`, matcher `Edit|Write`
- **Script:** [`.claude/hooks/check-file.sh`](.claude/hooks/check-file.sh)
- **Needs:** `jq`, plus the interpreter of each language you want checked

## Limits

The file is already written when the check runs. The hook reports; it does not undo. TypeScript and JSX are only checked when ESLint is installed in the project.

## Test

```bash
./test.sh
```
