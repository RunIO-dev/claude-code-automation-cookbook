# 39 A refactoring in small, tested steps

[`pipeline/refactor.sh`](pipeline/refactor.sh) plans a refactoring as at most five steps, lets Claude Code write tests that pin the current behavior, and then runs one fresh session per step. After each step the script runs the tests. A step that breaks them, or that edits a test, is undone. Every step that passes is one commit. A last read-only stage compares the old and the new code.

```bash
./pipeline/refactor.sh "In src/coupon.js and src/shipping.js, move \
the arithmetic into small pure helper functions. Keep the exported \
functions and everything they return or throw unchanged."
```

The work happens on a new `refactor/...` branch. Nothing is pushed and nothing is merged.

Settings through environment variables: `PIPELINE_MODEL` (default `sonnet`), `PIPELINE_TEST_CMD` (default `node --test`) and `PIPELINE_TEST_PATHS` (default `test tests`).

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
