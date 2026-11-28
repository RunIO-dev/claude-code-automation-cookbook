#!/usr/bin/env python3
"""MCP server for the feature flags of this project.

The flags are in a JSON file: {"name": {"enabled": bool, "note": str}}.
The path comes from FLAGS_FILE, or is flags.json in the project.
"""
import json
import os
import re

from mcp_stdio import Server

ROOT = os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd())
FLAGS_FILE = os.environ.get(
    "FLAGS_FILE", os.path.join(ROOT, "flags.json"))
server = Server("flags")


def load():
    with open(FLAGS_FILE, encoding="utf-8") as file:
        return json.load(file)


@server.tool("list_flags", "List all feature flags with their state.")
def list_flags():
    return load()


@server.tool(
    "get_flag",
    "Get one feature flag by name.",
    {"name": {"type": "string", "description": "Name of the flag"}},
    required=["name"],
)
def get_flag(name):
    flags = load()
    if name not in flags:
        known = ", ".join(sorted(flags))
        raise KeyError(f"no flag named {name}. Known flags: {known}")
    return flags[name]


@server.tool(
    "set_flag",
    "Switch a feature flag on or off. This changes flags.json.",
    {
        "name": {"type": "string", "description": "Name of the flag"},
        "enabled": {"type": "boolean"},
        "note": {"type": "string",
                 "description": "Why the flag was changed"},
    },
    required=["name", "enabled", "note"],
)
def set_flag(name, enabled, note):
    if not re.fullmatch(r"[a-z][a-z0-9_]*", name):
        raise ValueError("flag names are lower case with underscores")
    if not isinstance(enabled, bool):
        raise TypeError("enabled must be true or false")
    flags = load()
    flags[name] = {"enabled": enabled, "note": note}
    with open(FLAGS_FILE, "w", encoding="utf-8") as file:
        json.dump(flags, file, indent=2)
        file.write("\n")
    return f"{name} is now {'on' if enabled else 'off'}"


if __name__ == "__main__":
    server.run()
