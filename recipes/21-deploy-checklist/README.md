# 21 Deploy checklist

A skill that only you can start. A script collects the facts (branch, clean tree, tests, version, changelog), and Claude reads the changes since the last tag and answers GO or NO-GO. It never deploys.

- **Skill:** [`.claude/skills/deploy-check/SKILL.md`](.claude/skills/deploy-check/SKILL.md)
- **Script:** [`preflight.sh`](.claude/skills/deploy-check/scripts/preflight.sh)
- **Settings:** `RELEASE_BRANCH` (default `main`), `DEPLOY_TEST_CMD` (default `node --test`)

## Try it

`/deploy-check 1.1.0`

## Test

```bash
./test.sh
```

The test checks the files. It does not start Claude Code.
