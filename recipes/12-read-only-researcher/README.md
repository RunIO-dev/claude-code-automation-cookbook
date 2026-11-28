# 12 Read-only researcher

A subagent with the tools `Read`, `Grep` and `Glob` only. It answers questions about the code and cannot change anything.

- **Agent:** [`.claude/agents/code-researcher.md`](.claude/agents/code-researcher.md)

## Try it

Ask: *Use the code-researcher agent to find out what happens to the shipping cost when a coupon lowers an order below the free-shipping limit.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
