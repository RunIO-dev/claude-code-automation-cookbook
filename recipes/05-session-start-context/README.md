# 05 Session start context

Prints the branch, the last five commits, the uncommitted files and the first 40 lines of [`.claude/session-notes.md`](.claude/session-notes.md) when a session starts. Claude Code adds the text to Claude's context before the first prompt.

- **Event:** `SessionStart`, matcher `startup|resume|clear|compact`
- **Script:** [`.claude/hooks/session-context.sh`](.claude/hooks/session-context.sh)
- **Needs:** `git`

## Try it

```bash
git init && git commit --allow-empty -m "First commit"
claude
```

Ask: *Without running a command, which branch am I on?*

## Limits

The text is a snapshot from the start of the session. Output over 10,000 characters is replaced by a file path and a preview, so keep the notes file short.

## Test

```bash
./test.sh
```
