#!/usr/bin/env python3
"""MCP server that gives read-only access to one SQLite database.

The path comes from DB_PATH, or is data/shop.db in the project.
Three things keep it read-only: the file is opened in read-only
mode, the connection is set to query_only, and only one SELECT
statement is accepted.
"""
import os
import re
import sqlite3

from mcp_stdio import Server

ROOT = os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd())
DB_PATH = os.environ.get(
    "DB_PATH", os.path.join(ROOT, "data", "shop.db"))
MAX_ROWS = int(os.environ.get("DB_MAX_ROWS", "200"))
server = Server("shop-db")


def connect():
    connection = sqlite3.connect(f"file:{DB_PATH}?mode=ro", uri=True)
    connection.execute("PRAGMA query_only = ON")
    connection.row_factory = sqlite3.Row
    return connection


@server.tool("list_tables", "List the tables with their row counts.")
def list_tables():
    with connect() as db:
        names = [row[0] for row in db.execute(
            "SELECT name FROM sqlite_master WHERE type = 'table' "
            "AND name NOT LIKE 'sqlite_%' ORDER BY name")]
        return {name: db.execute(
            f'SELECT COUNT(*) FROM "{name}"').fetchone()[0]
            for name in names}


@server.tool(
    "describe_table",
    "Show the columns of one table and its CREATE statement.",
    {"table": {"type": "string"}},
    required=["table"],
)
def describe_table(table):
    with connect() as db:
        row = db.execute(
            "SELECT sql FROM sqlite_master WHERE type = 'table' "
            "AND name = ?", (table,)).fetchone()
        if row is None:
            raise KeyError(f"no table named {table}")
        return row["sql"]


@server.tool(
    "query",
    "Run one SELECT statement and return the rows as JSON. "
    f"At most {MAX_ROWS} rows are returned. Amounts are in cents.",
    {"sql": {"type": "string", "description": "One SELECT statement"}},
    required=["sql"],
)
def query(sql):
    statement = sql.strip().rstrip(";")
    if not re.match(r"(?is)^\s*(select|with)\b", statement):
        raise ValueError("only SELECT statements are allowed")
    if ";" in statement:
        raise ValueError("only one statement is allowed")
    with connect() as db:
        cursor = db.execute(statement)
        rows = [dict(row) for row in cursor.fetchmany(MAX_ROWS + 1)]
    shown = rows[:MAX_ROWS]
    result = {"rows": shown, "row_count": len(shown)}
    if len(rows) > MAX_ROWS:
        result["truncated"] = f"more than {MAX_ROWS} rows, add a LIMIT"
    return result


if __name__ == "__main__":
    server.run()
