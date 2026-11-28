# 16 Worktree isolation

A subagent with `isolation: worktree`. It works on its own branch in `.claude/worktrees/` and never touches your working tree.

- **Agent:** [`.claude/agents/experimenter.md`](.claude/agents/experimenter.md)
- **Setting:** [`.claude/settings.json`](.claude/settings.json) sets `worktree.baseRef` to `head`, so the copy starts from your current commit.

## Try it

```bash
git init && git add -A && git commit -m "Start"
claude
```

Ask: *Use the experimenter agent to try rewriting subtotal with a for...of loop.* Afterwards: `git worktree list`.

## Clean up

```bash
git worktree remove --force .claude/worktrees/<name>
git branch -D <branch>
```

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
