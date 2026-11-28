---
name: commit-message
description: Writes a commit message for the staged changes in this team's format. Use when the user asks for a commit message, or asks what to write for a commit.
allowed-tools: Bash(git diff *) Bash(git log *) Bash(git branch *)
---
## Staged changes

!`git diff --staged --stat`

!`git diff --staged`

## Recent commits, for the style

!`git log --oneline -5`

## Branch

!`git branch --show-current`

## Your task

Write one commit message for the staged changes above.

- First line: `<type>: <summary>`, at most 60 characters, imperative
  mood, no period. Types: feat, fix, refactor, docs, test, chore.
- If the branch name contains a ticket key such as SHOP-482, put it
  in front: `SHOP-482 fix: ...`.
- Then an empty line and a body of one to three lines that says why
  the change was made. Leave the body out for trivial changes.
- Describe only what is staged. Do not mention unstaged files.

Print the message in one code block and nothing else. Do not run
`git commit`. If nothing is staged, say so and stop.
