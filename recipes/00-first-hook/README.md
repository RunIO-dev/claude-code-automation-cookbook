# 00 Your first hook

The smallest useful hook: every shell command Claude is about to run is appended to `.claude/commands.log`.

- **Event:** `PreToolUse`, matcher `Bash`
- **Needs:** `jq`

## Try it

```bash
claude
```

Ask: *Run `echo hello` and then `date`.* Then look at the log:

```bash
cat .claude/commands.log
```

## Test

```bash
./test.sh
```
