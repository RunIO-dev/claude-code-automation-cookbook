# 38 From an issue to a reviewed branch

[`pipeline/issue-to-pr.sh`](pipeline/issue-to-pr.sh) takes the text of an issue and runs five stages: plan, implement, test, review and describe. Each model stage is a fresh `claude -p` run with its own tools and limits. The script runs the tests itself and makes the commit.

```bash
./pipeline/issue-to-pr.sh issues/coupon-percent.md
PIPELINE_MODEL=haiku ./pipeline/issue-to-pr.sh issues/loyalty-points.md
```

The first issue is clear and ends with a branch and a pull request description in `.git/pipeline/pr.md`. The second one leaves a business decision open, and the plan stage stops the pipeline with a question.

Nothing is pushed unless you add `--push`, which needs the `gh` command and a remote. The author of the book did not run the `--push` path.

[`pipeline/stage.sh`](pipeline/stage.sh) is the helper that recipes 39 and 40 use as well.

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
