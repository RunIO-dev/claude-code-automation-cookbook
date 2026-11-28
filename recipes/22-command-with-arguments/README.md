# 22 A command with arguments

A slash command with two named arguments: the file to test and an optional focus.

- **Skill:** [`.claude/skills/add-test/SKILL.md`](.claude/skills/add-test/SKILL.md)

## Try it

`/add-test src/shipping.js the express method`

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
