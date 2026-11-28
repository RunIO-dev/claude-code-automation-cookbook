# 32 claude -p in a shell script

[`explain-failure.sh`](explain-failure.sh) runs a command and, when it fails, asks Claude Code for the cause. The answer arrives as JSON in a fixed shape and is printed as four lines. The exit code of the command is kept.

```bash
./explain-failure.sh node --test
```

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
