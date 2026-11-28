# 14 Parallel agents

A small, cheap subagent with a fixed report format, meant to be started several times at once, one per module.

- **Agent:** [`.claude/agents/module-explorer.md`](.claude/agents/module-explorer.md)

## Try it

Ask: *Run one module-explorer agent for each file in src, in parallel, then give me one table.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
