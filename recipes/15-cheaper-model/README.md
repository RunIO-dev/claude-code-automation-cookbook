# 15 A cheaper model for routine agents

A changelog writer that always runs on Haiku, whatever model the main conversation uses.

- **Agent:** [`.claude/agents/changelog-writer.md`](.claude/agents/changelog-writer.md)

## Try it

In a repository with a tag and some commits after it, ask: *Write the changelog entry for everything since the last tag.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
