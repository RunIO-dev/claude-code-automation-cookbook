# 37 Cost and turn limits

[`claude-budget.sh`](claude-budget.sh) runs `claude -p` with a turn limit, a spending limit, a time limit and a daily budget, and keeps a ledger of every run.

```bash
./claude-budget.sh run review "Review the last commit" --model haiku
./claude-budget.sh report
```

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
