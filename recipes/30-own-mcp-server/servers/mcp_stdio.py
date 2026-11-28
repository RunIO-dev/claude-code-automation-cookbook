"""A minimal MCP server over standard input and output.

It implements the part of the Model Context Protocol that a tool
server needs: initialize, ping, tools/list and tools/call. Messages
are JSON-RPC 2.0, one JSON object per line. Only the Python standard
library is used.
"""
import json
import sys


class Server:
    def __init__(self, name, version="1.0.0"):
        self.info = {"name": name, "version": version}
        self.tools = {}

    def tool(self, name, description, properties=None, required=()):
        """Registers the decorated function as a tool."""
        def register(function):
            self.tools[name] = {
                "function": function,
                "spec": {
                    "name": name,
                    "description": description,
                    "inputSchema": {
                        "type": "object",
                        "properties": properties or {},
                        "required": list(required),
                    },
                },
            }
            return function
        return register

    def handle(self, message):
        """Returns the result for one request, or raises an error."""
        method = message.get("method")
        params = message.get("params") or {}
        if method == "initialize":
            return {
                "protocolVersion": params.get(
                    "protocolVersion", "2024-11-05"),
                "capabilities": {"tools": {}},
                "serverInfo": self.info,
            }
        if method == "ping":
            return {}
        if method == "tools/list":
            return {"tools": [t["spec"] for t in self.tools.values()]}
        if method == "tools/call":
            return self.call(params.get("name"),
                             params.get("arguments") or {})
        raise LookupError(f"Method not found: {method}")

    def call(self, name, arguments):
        if name not in self.tools:
            return text_result(f"Unknown tool: {name}", error=True)
        try:
            result = self.tools[name]["function"](**arguments)
        except Exception as error:  # the model reads this message
            return text_result(f"{type(error).__name__}: {error}",
                               error=True)
        if not isinstance(result, str):
            result = json.dumps(result, indent=2, default=str)
        return text_result(result)

    def run(self):
        for line in sys.stdin:
            line = line.strip()
            if not line:
                continue
            try:
                message = json.loads(line)
            except json.JSONDecodeError:
                continue
            if "id" not in message:
                continue  # a notification needs no answer
            reply = {"jsonrpc": "2.0", "id": message["id"]}
            try:
                reply["result"] = self.handle(message)
            except LookupError as error:
                reply["error"] = {"code": -32601, "message": str(error)}
            sys.stdout.write(json.dumps(reply) + "\n")
            sys.stdout.flush()


def text_result(text, error=False):
    return {"content": [{"type": "text", "text": text}],
            "isError": error}
