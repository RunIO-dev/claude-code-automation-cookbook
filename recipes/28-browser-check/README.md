# 28 Check a change in a browser

An MCP server with two tools, built on headless Chrome: `page_text` returns the text a visitor can read after the scripts have run, and `screenshot` saves a PNG that Claude opens with its Read tool. It only visits `localhost` unless you set `BROWSER_ALLOWED_HOSTS`.

- **Server:** [`servers/browser_server.py`](servers/browser_server.py)
- **Demo page:** [`site/`](site), with two planted bugs
- **Needs:** `python3`, and Chrome or Chromium

## Try it

Ask: *Customers say the product page in site/ shows a broken price and no stock information. Serve the folder locally, look at it with the browser tools, fix it, and check again.*

## Test

```bash
./test.sh
```

The test does not start Claude Code.
