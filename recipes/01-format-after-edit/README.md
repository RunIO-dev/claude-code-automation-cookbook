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

## Variant: files created with a shell command

The hook sees only the `Edit` and `Write` tools. A file Claude creates with a shell command is not formatted by it. Two more scripts cover that case:

- [`.claude/hooks/remember-changed.sh`](.claude/hooks/remember-changed.sh) runs at `SessionStart` and records which files were already changed.
- [`.claude/hooks/format-changed.sh`](.claude/hooks/format-changed.sh) runs at `Stop` and formats every file that `git status` reports as changed since then.

[`.claude/settings.with-stop-hook.json`](.claude/settings.with-stop-hook.json) registers all three hooks. Copy it over `settings.json` to use the variant. It needs a git repository.

## Limits

The variant skips a file that was already changed before the session, even if Claude changes it again with a shell command.

## Test

```bash
./test.sh
```
