# Claude Code Automation Cookbook

Working code for the book *The Claude Code Automation Cookbook* by Amer Malik Mohammed ([runio.dev](https://runio.dev)).

**Get the book on Amazon:** [paperback](https://www.amazon.com/dp/B0HT9HH7N5) · [Kindle](https://www.amazon.com/dp/B0HK64TVY8)

Each recipe is a small project you can open with Claude Code. It holds the configuration, the scripts, and a `test.sh` that checks the scripts without calling Claude.

## Recipes

### Hooks

| # | Recipe | Event | What it does |
|---|--------|-------|--------------|
| 00 | [Your first hook](recipes/00-first-hook) | `PreToolUse` | Logs every shell command Claude is about to run |
| 01 | [Format after edit](recipes/01-format-after-edit) | `PostToolUse` | Formats every file Claude writes, using the project's own formatter |
| 02 | [Protect files](recipes/02-protect-files) | `PreToolUse` | Refuses edits to paths listed in a glob file |
| 03 | [Tests before stop](recipes/03-tests-before-stop) | `Stop` | Keeps Claude working while the test suite fails, with a retry limit |
| 04 | [Block dangerous commands](recipes/04-block-dangerous-commands) | `PreToolUse` | Denies destructive shell commands and asks before publishing ones |
| 05 | [Session start context](recipes/05-session-start-context) | `SessionStart` | Gives Claude the branch, recent commits and team notes before the first prompt |
| 06 | [Notify when waiting](recipes/06-notify-when-waiting) | `Notification` | Desktop or phone notification when Claude needs you |
| 07 | [Audit log](recipes/07-audit-log) | `PostToolUse` | One JSON line per tool call |
| 08 | [Prompt context](recipes/08-prompt-context) | `UserPromptSubmit` | Adds branch, ticket and date to every prompt |
| 09 | [Check changed files](recipes/09-check-changed-files) | `PostToolUse` | Lints or syntax-checks each file Claude writes |
| 10 | [Debug a hook](recipes/10-debug-a-hook) | any | A configuration checker and a trace wrapper |

### Subagents

| # | Recipe | What it does |
|---|--------|--------------|
| 11 | [Code reviewer](recipes/11-code-reviewer) | Reviews every change before Claude reports it done |
| 12 | [Read-only researcher](recipes/12-read-only-researcher) | Answers questions about the code and cannot change it |
| 13 | [Test writer](recipes/13-test-writer) | Writes tests; a hook keeps its edits inside `test/` |
| 14 | [Parallel agents](recipes/14-parallel-agents) | One small agent per module, all at once |
| 15 | [Cheaper model](recipes/15-cheaper-model) | Routine work on Haiku beside a larger main model |
| 16 | [Worktree isolation](recipes/16-worktree-isolation) | Experiments in a separate copy of the repository |
| 17 | [Handoff files](recipes/17-handoff-files) | Passes full findings between agents through a file |
| 18 | [When not to delegate](recipes/18-when-not-to-delegate) | Measures direct work against delegation |

### Skills and slash commands

| # | Recipe | What it does |
|---|--------|--------------|
| 19 | [Your first skill](recipes/19-first-skill) | A commit message in the team's format, from the staged diff |
| 20 | [Skill with scripts](recipes/20-skill-with-scripts) | Database migrations with a rules file and two helper scripts |
| 21 | [Deploy checklist](recipes/21-deploy-checklist) | A GO or NO-GO answer that only you can ask for |
| 22 | [Command with arguments](recipes/22-command-with-arguments) | `/add-test <file> [focus]` |
| 23 | [Team skills](recipes/23-team-skills) | Skills in a monorepo, an index and a CI check |
| 24 | [Skill descriptions](recipes/24-skill-descriptions) | Measures how often a description makes the skill load |
| 25 | [Plugin](recipes/25-plugin) | A skill, an agent and a hook in one installable package |

### MCP

| # | Recipe | What it does |
|---|--------|--------------|
| 26 | [Database, read-only](recipes/26-database-read-only) | Claude queries SQLite and cannot change it |
| 27 | [GitHub access](recipes/27-github-access) | Read freely, ask before writing, never touch secrets |
| 28 | [Browser check](recipes/28-browser-check) | Page text and screenshots through headless Chrome |
| 29 | [Project MCP config](recipes/29-project-mcp-config) | One `.mcp.json` for the whole team |
| 30 | [Own MCP server](recipes/30-own-mcp-server) | A tool server in 90 lines, no dependencies |
| 31 | [Limit MCP tools](recipes/31-limit-mcp-tools) | Deny the tools that write |

### Headless mode and CI

| # | Recipe | What it does |
|---|--------|--------------|
| 32 | [Headless script](recipes/32-headless-script) | Explains a failed command, with JSON output |
| 33 | [PR review](recipes/33-pr-review) | Reviews a diff and blocks on critical findings |
| 34 | [Fix failing tests](recipes/34-fix-failing-tests) | Repairs the source inside hard limits |
| 35 | [Nightly report](recipes/35-nightly-report) | What changed and what needs attention |
| 36 | [Batch](recipes/36-batch) | One prompt, many files, in parallel, resumable |
| 37 | [Cost limits](recipes/37-cost-limits) | A daily budget and a spending ledger |

### Pipelines

| # | Recipe | What it does |
|---|--------|--------------|
| 38 | [Issue to pull request](recipes/38-issue-to-pr) | Plan, implement, test, review and describe |
| 39 | [Safe refactoring](recipes/39-safe-refactor) | Pinned tests, one commit per step, undo on failure |
| 40 | [Release](recipes/40-release) | Notes, version, changelog, and a GO or NO-GO |

## Use a hook recipe in your project

1. Copy the recipe's `.claude/hooks` folder and any rule file next to it into your project's `.claude` folder.
2. Merge the recipe's `.claude/settings.json` into yours. If you already have a `hooks` key, add the event inside it; do not replace the object.
3. Make the scripts executable: `chmod +x .claude/hooks/*.sh`.
4. Start Claude Code in the project and run `/hooks` to confirm the hook is listed.

## Requirements

- Claude Code. Recipes were tested on version 2.1.332.
- `bash` and [`jq`](https://jqlang.org/). Individual recipes list anything else they need.

## Run the tests

```bash
./tests/run-all.sh
```

The tests feed each hook the JSON that Claude Code sends and check the exit code and output. They do not start Claude Code and cost nothing to run.

## License

MIT. See [LICENSE](LICENSE).
