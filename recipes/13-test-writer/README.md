# 13 Test writer limited to the test directory

A subagent that writes tests, and a hook that refuses its writes outside `test/`. The hook reads the allowed paths per agent from [`.claude/agent-write-rules`](.claude/agent-write-rules) and does not restrict the main conversation.

- **Agent:** [`.claude/agents/test-writer.md`](.claude/agents/test-writer.md)
- **Hook:** [`.claude/hooks/limit-agent-writes.sh`](.claude/hooks/limit-agent-writes.sh), `PreToolUse` on `Edit|Write|NotebookEdit`
- **Needs:** `jq`

## Try it

Ask: *Use the test-writer agent to add tests for src/coupon.js.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
