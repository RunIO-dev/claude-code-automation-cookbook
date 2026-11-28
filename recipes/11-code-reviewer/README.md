# 11 Code reviewer

A subagent that reviews the uncommitted changes, and a rule in `CLAUDE.md` that sends every change to it.

- **Agent:** [`.claude/agents/code-reviewer.md`](.claude/agents/code-reviewer.md)
- **Rule:** [`CLAUDE.md`](CLAUDE.md)

## Try it

```bash
git init && git add -A && git commit -m "Start"
claude
```

Ask: *Add a function removeItem(cart, sku, qty) to src/cart.js.* Claude makes the change, starts the reviewer, and fixes what it reports.

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
