# 03 Tests before stop

Runs the test suite when Claude tries to finish. If it fails, Claude gets the output and keeps working, up to three attempts per session.

- **Event:** `Stop`
- **Script:** [`.claude/hooks/tests-before-stop.sh`](.claude/hooks/tests-before-stop.sh)
- **Needs:** `jq`, `git`, and your test command. The demo uses Node's built-in runner (`node --test`, Node 20 or later).

## Configure

Set the command at the top of the script, or export `CLAUDE_TEST_CMD`:

```bash
export CLAUDE_TEST_CMD="vendor/bin/phpunit"
```

## Try it

```bash
git init && git add -A && git commit -m init
claude
```

Ask: *Change withTax in src/price.js to use Math.floor instead of Math.round.* The existing test fails, and Claude is sent back with the failure.

## Limits

The suite runs only inside a git repository and only when the working tree changed since the last passing run. After three failed attempts Claude is allowed to stop, and you see a message saying so.

## Test

```bash
./test.sh
```
