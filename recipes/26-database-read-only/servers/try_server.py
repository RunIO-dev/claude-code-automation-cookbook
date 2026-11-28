#!/usr/bin/env python3
"""Talks to a stdio MCP server without Claude Code.

  try_server.py <server.py> list
  try_server.py <server.py> call <tool> ['{"json": "arguments"}']

Prints the server's answer. Exits 1 when a tool reports an error.
"""
import json
import subprocess
import sys


def main():
    if len(sys.argv) < 3 or sys.argv[2] not in ("list", "call"):
        sys.exit(__doc__)
    script, action = sys.argv[1], sys.argv[2]
    requests = [{"jsonrpc": "2.0", "id": 1, "method": "initialize",
                 "params": {"protocolVersion": "2024-11-05",
                            "capabilities": {},
                            "clientInfo": {"name": "try",
                                           "version": "1"}}},
                {"jsonrpc": "2.0",
                 "method": "notifications/initialized"}]
    if action == "list":
        requests.append({"jsonrpc": "2.0", "id": 2,
                         "method": "tools/list"})
    else:
        arguments = {}
        if len(sys.argv) > 4:
            arguments = json.loads(sys.argv[4])
        requests.append({"jsonrpc": "2.0", "id": 2,
                         "method": "tools/call",
                         "params": {"name": sys.argv[3],
                                    "arguments": arguments}})
    text = "".join(json.dumps(r) + "\n" for r in requests)
    done = subprocess.run([sys.executable, script], input=text,
                          capture_output=True, text=True, timeout=30)
    replies = [json.loads(line) for line in done.stdout.splitlines()]
    answer = next((r for r in replies if r.get("id") == 2), None)
    if answer is None:
        sys.exit(f"no answer from the server\n{done.stderr}")
    if "error" in answer:
        sys.exit(f"protocol error: {answer['error']['message']}")
    result = answer["result"]
    if action == "list":
        for tool in result["tools"]:
            print(f"{tool['name']}: {tool['description']}")
        return
    print(result["content"][0]["text"])
    if result.get("isError"):
        sys.exit(1)


if __name__ == "__main__":
    main()
