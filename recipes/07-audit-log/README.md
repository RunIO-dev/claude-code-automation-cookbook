# 07 Audit log

Appends one JSON line for every finished tool call to `.claude/audit/YYYY-MM-DD.jsonl`: time, session, tool, target, duration, and whether it failed.

- **Events:** `PostToolUse` and `PostToolUseFailure`, no matcher
- **Script:** [`.claude/hooks/audit-log.sh`](.claude/hooks/audit-log.sh)
- **Needs:** `jq`

## Read the log

```bash
jq -r "[.time, .tool, .target] | @tsv" .claude/audit/*.jsonl
jq -r "select(.ok | not)" .claude/audit/*.jsonl
```

## Limits

A call that was denied never ran, so it is not in this log. The log is a file in the project: Claude can read and change it. For a record that must be trusted, send the lines to another machine.

## Test

```bash
./test.sh
```
