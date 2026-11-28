# Claude Code Automation Cookbook

Working code for the book *The Claude Code Automation Cookbook* by Amer Malik Mohammed ([runio.dev](https://runio.dev)). The book is in progress; recipes are added here as they are finished.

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

## Use a recipe in your project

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
