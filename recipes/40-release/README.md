# 40 A release with a final check

[`pipeline/release.sh`](pipeline/release.sh) prepares a release: plain preflight checks, release notes written from the commits since the last tag, the new version number, the changelog entry, the tests, and a GO or NO-GO from a fresh read-only run. On GO it makes one commit and one annotated tag. On NO-GO it takes everything back.

The folder needs a history to release. Make a copy and let [`demo-history.sh`](demo-history.sh) create a tag `v1.2.0` and four commits after it:

```bash
cp -r recipes/40-release /tmp/release-demo && cd /tmp/release-demo
git init -q -b main . && ./demo-history.sh
./pipeline/release.sh          # the notes stage proposes the version
./pipeline/release.sh minor    # or you name it
```

A version smaller than the one that the notes stage proposes is refused. Everything stays local. The script prints the two commands that publish the release and does not run them.

Settings through environment variables: `PIPELINE_MODEL` (default `sonnet`), `PIPELINE_TEST_CMD` (default `node --test`) and `PIPELINE_MAIN` (default `main`).

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
