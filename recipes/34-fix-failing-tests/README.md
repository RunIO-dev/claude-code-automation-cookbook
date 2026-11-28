# 34 Fix failing tests, with limits

[`scripts/fix-tests.sh`](scripts/fix-tests.sh) runs the tests and, when they fail, lets Claude Code try to repair the source. It stops when Claude touches tests or CI files, when the change is larger than 60 lines, when Claude changes nothing, or after two attempts. In every one of these cases the working tree is restored.

- **Workflow:** [`ci/fix-ci.yml`](ci/fix-ci.yml) opens a pull request with the fix and never pushes to the failing branch

The workflow file was not run on GitHub by the author of the book. The script that it calls was.

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
