---
name: deploy-check
description: Runs the pre-deployment checklist and gives a go or no-go answer. Run it by hand before a release.
argument-hint: "[version]"
disable-model-invocation: true
allowed-tools: Bash(bash ${CLAUDE_SKILL_DIR}/scripts/*) Bash(git log *) Bash(git diff *)
---
## Facts collected by the preflight script

!`bash ${CLAUDE_SKILL_DIR}/scripts/preflight.sh $ARGUMENTS`

## Your task

Decide whether this project is ready to deploy. Use the facts above.
Do not repeat the commands that the script already ran.

1. Every line that starts with FAIL is a blocker. Explain each one in
   a sentence and say how to fix it.
2. Read the changes since the last tag with `git log` and `git diff`.
   Look for what a script cannot see: a migration without a rollback,
   a changed environment variable, a removed public function, debug
   output left in the code.
3. Answer with this table and a verdict:

       | Check | Result | Note |
       |-------|--------|------|

       Verdict: GO or NO-GO, with one sentence.

You only report. Do not deploy, tag, push, commit or change files,
even if everything passes.
