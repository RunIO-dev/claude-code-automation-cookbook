# 01 Format after edit

Formats each file right after Claude writes or edits it, so diffs never contain style noise.

- **Event:** `PostToolUse`, matcher `Edit|Write`
- **Script:** [`.claude/hooks/format-file.sh`](.claude/hooks/format-file.sh)
- **Needs:** `jq`, and a formatter for your language. The script looks for Prettier, Pint, PHP-CS-Fixer, Ruff, Black and gofmt, preferring the copy inside the project.

## Try it

```bash
npm install
claude
```

Ask: *Use the Write tool to create src/sum.js with `export const sum=(a,b)=>{return a+b}` on one line.* Open the file afterwards; Prettier has reformatted it.

## Limits

The hook sees only the `Edit` and `Write` tools. A file Claude creates with a shell command is not formatted.

## Test

```bash
./test.sh
```
