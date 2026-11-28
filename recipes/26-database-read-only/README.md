# 26 A database, read-only

An MCP server that lets Claude query a SQLite database and cannot change it: the file is opened read-only, the connection is set to `query_only`, and only a single `SELECT` is accepted.

- **Server:** [`servers/sqlite_readonly.py`](servers/sqlite_readonly.py), Python standard library only
- **Configuration:** [`.mcp.json`](.mcp.json)
- **Needs:** `python3`, `sqlite3`

## Try it

```bash
sqlite3 data/shop.db < data/seed.sql
claude
```

Approve the `shop-db` server, then ask: *Which country has the highest paid revenue?*

## Test

```bash
./test.sh
```

The test does not start Claude Code.
