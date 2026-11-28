# 25 A plugin

The skill from recipe 19, the agent from recipe 11 and the hook from recipe 09, packaged as one plugin in [`shop-toolkit/`](shop-toolkit).

## Try it

```bash
claude plugin validate ./shop-toolkit
claude --plugin-dir ./shop-toolkit
```

Then type `/shop-toolkit:commit-message`.

[`build-plugin.sh`](build-plugin.sh) copies the components from their recipes again after you change them.

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
