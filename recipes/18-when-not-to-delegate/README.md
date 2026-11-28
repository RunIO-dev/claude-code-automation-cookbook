# 18 When not to delegate

[`measure.sh`](measure.sh) asks Claude Code the same question twice, once answered directly and once through a subagent, and prints time, cost, turns and output tokens.

```bash
./measure.sh "What does orderTotal return for one item of 6000 cents?"
```

The script starts two real sessions and costs a little money each time.

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
