---
name: pr-description
description: Writes the pull request description in this team's template from the commits on the current branch. Use when the user asks for a PR description or is about to open a pull request.
allowed-tools: Bash(git log *) Bash(git diff *) Bash(git merge-base *)
---
Write a pull request description for the current branch.

1. Find the base with `git merge-base HEAD main`.
2. Read `git log --format='%s%n%b' <base>..HEAD` and
   `git diff --stat <base>..HEAD`. Read the full diff of any file
   whose purpose is not clear from the commit messages.
3. Fill in this template. Keep every heading. Write "None" where a
   section does not apply.

       ## What changed
       Two to four bullet points, for a reviewer who has not seen
       the ticket.

       ## Why

       ## How to test
       Numbered steps that a reviewer can follow.

       ## Risks and rollback

Print only the description. Do not create the pull request.
