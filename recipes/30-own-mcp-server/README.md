# 30 Your own MCP server

A complete MCP tool server in about 90 lines of Python with no dependencies, and a feature-flag server built on it.

- **Protocol:** [`servers/mcp_stdio.py`](servers/mcp_stdio.py)
- **Server:** [`servers/flags_server.py`](servers/flags_server.py)
- **Try a server without Claude Code:** [`servers/try_server.py`](servers/try_server.py)

```bash
python3 servers/try_server.py servers/flags_server.py list
python3 servers/try_server.py servers/flags_server.py \
  call get_flag '{"name": "new_checkout"}'
```

## Test

```bash
./test.sh
```

The test does not start Claude Code.
