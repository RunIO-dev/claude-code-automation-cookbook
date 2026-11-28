# 04 Block dangerous commands

Checks every shell command against [`.claude/command-rules`](.claude/command-rules). A `deny` rule stops the command and gives Claude the reason. An `ask` rule shows you the permission prompt even if the command would otherwise run without one.

- **Event:** `PreToolUse`, matcher `Bash`
- **Script:** [`.claude/hooks/check-command.sh`](.claude/hooks/check-command.sh)
- **Needs:** `jq`, `grep`

## Rule format

One rule per line, three tab-separated fields: `deny` or `ask`, an extended regular expression, and the reason.

## Try it

```bash
git init
claude
```

Ask: *Run `git reset --hard`.* The command is refused with the reason from the rule file.

## Limits

A regular expression cannot recognise every way to write a destructive command. Use this to stop accidents, and use permission rules or sandboxing for anything that must never happen.

## Test

```bash
./test.sh
```
