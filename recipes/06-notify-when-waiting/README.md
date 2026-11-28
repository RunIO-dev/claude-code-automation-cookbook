# 06 Notify when Claude is waiting

Sends a desktop notification when a permission prompt has waited about six seconds, or when Claude has been finished for about a minute. Set `NTFY_TOPIC` to also get the message on your phone through [ntfy](https://ntfy.sh).

- **Event:** `Notification`, matcher `permission_prompt|idle_prompt`
- **Script:** [`.claude/hooks/notify.sh`](.claude/hooks/notify.sh)
- **Needs:** `jq`, and `notify-send` (Linux) or `osascript` (macOS)

## Try it

Start `claude --permission-mode default`, ask it to run `touch x.txt`, and leave the prompt unanswered for a few seconds.

## Limits

The hook does not fire in `claude -p` runs, and not while you are typing. A topic on the public ntfy server can be read by anyone who knows its name: pick a long random name and send no secrets.

## Test

```bash
./test.sh
```
