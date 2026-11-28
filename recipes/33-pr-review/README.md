# 33 Review every pull request

[`scripts/review-diff.sh`](scripts/review-diff.sh) reviews the changes between a base and `HEAD` and prints Markdown. Claude gets read-only tools and a JSON schema for the findings. A critical finding gives exit code 1.

- **Prompt:** [`scripts/review-prompt.md`](scripts/review-prompt.md)
- **Schema:** [`scripts/review-schema.json`](scripts/review-schema.json)
- **Workflow:** [`ci/pr-review.yml`](ci/pr-review.yml) posts the review as a pull request comment

```bash
scripts/review-diff.sh origin/main
```

The workflow file was not run on GitHub by the author of the book. The script that it calls was.

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
