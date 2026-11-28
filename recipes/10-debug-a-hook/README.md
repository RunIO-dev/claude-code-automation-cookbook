# 10 Debug a hook

Two tools for a hook that does nothing.

- [`.claude/hooks/hook-doctor.sh`](.claude/hooks/hook-doctor.sh) reads your settings files and reports invalid JSON, unknown event names, lower-case tool matchers, entries without a `hooks` array, and scripts that are missing or not executable.
- [`.claude/hooks/hook-trace.sh`](.claude/hooks/hook-trace.sh) wraps any hook and records its input, output and exit code in `.claude/hook-trace.log`.

## Try it

```bash
.claude/hooks/hook-doctor.sh fixtures/broken-settings.json
claude        # ask it to run: echo hello
cat .claude/hook-trace.log
```

The demo hook `say-no.sh` prints a decision at the wrong level of the JSON. The trace shows the output, and the command still runs.

## Test

```bash
./test.sh
```
