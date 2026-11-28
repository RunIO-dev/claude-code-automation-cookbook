# 24 Skill descriptions that trigger

[`trigger-test.sh`](trigger-test.sh) runs the prompts in [`prompts.txt`](prompts.txt) and reports for each one whether Claude loaded the skill. Use it to compare two wordings of a description; [`variants/`](variants) holds the two that the book compares.

```bash
./trigger-test.sh money
```

Each prompt starts a short Claude Code session and costs a little money.

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
