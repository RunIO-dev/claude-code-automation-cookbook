# 31 Limit which MCP tools Claude may call

The flags server from recipe 30 with its writing tool denied. The two reading tools are allowed, and a `flag-reader` agent gets only those two.

- **Rules:** [`.claude/settings.json`](.claude/settings.json)
- **Agent:** [`.claude/agents/flag-reader.md`](.claude/agents/flag-reader.md)

A denied tool is removed from the list that Claude sees. The deny rule holds even when a tool pattern on the command line would allow it.

## Test

```bash
./test.sh
```

The test does not start Claude Code.
