#!/usr/bin/env python3
"""MCP server that looks at a web page with headless Chrome.

Two tools: page_text returns what a visitor can read after the
scripts have run, and screenshot saves a PNG that Claude can open
with its Read tool. Only the hosts in BROWSER_ALLOWED_HOSTS can be
visited; the default is this machine.
"""
import html
import os
import re
import shutil
import subprocess
import time
from urllib.parse import urlparse

from mcp_stdio import Server

ROOT = os.environ.get("CLAUDE_PROJECT_DIR", os.getcwd())
SHOTS = os.path.join(ROOT, ".screenshots")
ALLOWED = os.environ.get(
    "BROWSER_ALLOWED_HOSTS", "localhost,127.0.0.1").split(",")
CANDIDATES = ("google-chrome", "chromium", "chromium-browser", "chrome")
server = Server("browser")


def chrome(url, *flags):
    parts = urlparse(url)
    if parts.scheme not in ("http", "https") or \
            parts.hostname not in ALLOWED:
        raise ValueError(f"only these hosts are allowed: {ALLOWED}")
    binary = os.environ.get("BROWSER_BIN") or next(
        (c for c in CANDIDATES if shutil.which(c)), None)
    if binary is None:
        raise RuntimeError("no Chrome or Chromium, set BROWSER_BIN")
    done = subprocess.run(
        [binary, "--headless=new", "--disable-gpu", "--hide-scrollbars",
         "--virtual-time-budget=4000", *flags, url],
        capture_output=True, text=True, timeout=60)
    if done.returncode != 0:
        raise RuntimeError(done.stderr.strip()[-500:])
    return done.stdout


@server.tool(
    "page_text",
    "Load a page, run its scripts, and return the visible text.",
    {"url": {"type": "string"}},
    required=["url"],
)
def page_text(url):
    dom = chrome(url, "--dump-dom")
    dom = re.sub(r"(?is)<(script|style|noscript).*?</\1>", " ", dom)
    title = re.search(r"(?is)<title>(.*?)</title>", dom)
    text = html.unescape(re.sub(r"(?s)<[^>]+>", " ", dom))
    text = re.sub(r"\s+", " ", text).strip()
    return {"title": title.group(1).strip() if title else "",
            "text": text[:8000]}


@server.tool(
    "screenshot",
    "Save a PNG screenshot of a page and return the file path. "
    "Open the file with the Read tool to look at it.",
    {"url": {"type": "string"},
     "width": {"type": "integer", "description": "Default 1280"},
     "height": {"type": "integer", "description": "Default 800"}},
    required=["url"],
)
def screenshot(url, width=1280, height=800):
    os.makedirs(SHOTS, exist_ok=True)
    path = os.path.join(SHOTS, f"shot-{int(time.time() * 1000)}.png")
    chrome(url, f"--screenshot={path}",
           f"--window-size={int(width)},{int(height)}")
    if not os.path.exists(path):
        raise RuntimeError("Chrome did not write the screenshot")
    return path


if __name__ == "__main__":
    server.run()
