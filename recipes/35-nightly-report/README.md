# 35 A nightly report

[`scripts/nightly-report.sh`](scripts/nightly-report.sh) collects the facts of the last day (commits, test result, files without tests, TODO markers), lets Claude Code read the commits, and writes `reports/YYYY-MM-DD.md`. On a day without commits Claude is not called.

- **Schedule with cron:** `30 3 * * 1-5 cd /srv/shop && scripts/nightly-report.sh`
- **Schedule with GitHub Actions:** [`ci/nightly.yml`](ci/nightly.yml), not run on GitHub by the author of the book

## Test

```bash
./test.sh
```

The test uses a stand-in for the `claude` command and costs nothing.
