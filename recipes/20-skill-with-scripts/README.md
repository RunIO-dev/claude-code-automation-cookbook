# 20 A skill with scripts and a reference file

A skill that writes database migrations. The rules are in a reference file that Claude reads when the skill runs, and two scripts do what a script does better than a model: find the next number and check the result.

- **Skill:** [`.claude/skills/migration/`](.claude/skills/migration)
- **Rules:** [`rules.md`](.claude/skills/migration/rules.md)
- **Scripts:** [`next-migration.sh`](.claude/skills/migration/scripts/next-migration.sh), [`check-migration.sh`](.claude/skills/migration/scripts/check-migration.sh)

## Try it

Ask: *Orders need a discount amount and a link to the coupon that was used.*

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
