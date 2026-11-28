# 36 Batch work across many files

[`scripts/batch.sh`](scripts/batch.sh) applies one prompt to many files, one Claude Code run per file, three at a time. Results are kept in `.batch/`, so a second start only repeats the files that failed.

```bash
scripts/batch.sh prompts/add-jsdoc.md src/*.js
```

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
