# 19 Your first skill

A skill that writes a commit message for the staged changes in a fixed team format. The staged diff is inserted into the skill before Claude reads it.

- **Skill:** [`.claude/skills/commit-message/SKILL.md`](.claude/skills/commit-message/SKILL.md)

## Try it

Stage a change, start `claude`, and type `/commit-message`, or ask *What should I write for this commit?*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
