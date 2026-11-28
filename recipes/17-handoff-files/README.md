# 17 Handoff files

Two subagents that pass work through a file. The investigator writes everything it found to `handoff/<topic>.md`. The implementer gets only the path.

- **Agents:** [`investigator`](.claude/agents/investigator.md), [`implementer`](.claude/agents/implementer.md)
- **Planted bug:** `src/coupon.js` rejects a coupon on its last valid day.

## Try it

Ask: *Customers report that a coupon stops working on its last valid day. Use the investigator agent to find the cause, then give the implementer agent the path of the handoff file.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
