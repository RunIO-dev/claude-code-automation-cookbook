# 27 GitHub issues and pull requests

Permission rules for the `gh` command: reading issues, pull requests and workflow runs is allowed, writing asks first, and commands that touch secrets, authentication or repository settings are denied.

- **Rules:** [`.claude/settings.json`](.claude/settings.json)
- **Instructions:** [`CLAUDE.md`](CLAUDE.md)
- **Needs:** the [GitHub CLI](https://cli.github.com), logged in with `gh auth login`

Project `allow` rules apply after you accept the trust dialog for the folder. In a headless run, pass the file with `--settings .claude/settings.json`.

## Test

```bash
./test.sh
```

The test does not start Claude Code.
