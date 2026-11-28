# 29 Project-scoped servers with .mcp.json

One [`.mcp.json`](.mcp.json) in the repository gives the whole team the same two servers. Paths and limits come from environment variables with defaults, so no machine-specific value and no secret is committed.

- **Settings:** [`.claude/settings.json`](.claude/settings.json) pre-approves the two servers and their read tools for people who trust the folder
- **Setup:** `./setup.sh` builds the demo database

```bash
./setup.sh
claude mcp list
```

## Test

```bash
./test.sh
```

The test does not start Claude Code.
