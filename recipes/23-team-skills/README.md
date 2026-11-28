# 23 Team skills in the repository

A small monorepo with a skill for the whole repository and a skill that belongs to one package, plus two scripts for a team: an index for the README and a checker for CI.

- **Skills:** [`pr-description`](.claude/skills/pr-description/SKILL.md), [`component`](packages/web/.claude/skills/component/SKILL.md)
- **Scripts:** [`scripts/skills-index.sh`](scripts/skills-index.sh), [`scripts/check-skills.sh`](scripts/check-skills.sh)
- **CI:** [`ci/skills-check.yml`](ci/skills-check.yml)

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
