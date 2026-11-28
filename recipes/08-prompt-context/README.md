# 08 Prompt context

Adds the current branch, the ticket number found in the branch name, and the date to every prompt.

- **Event:** `UserPromptSubmit`
- **Script:** [`.claude/hooks/prompt-context.sh`](.claude/hooks/prompt-context.sh)
- **Needs:** `git`, `jq`
- **Setting:** `TICKET_PATTERN`, an extended regular expression. The default matches keys such as `SHOP-482`.

## Try it

```bash
git init -b feature/SHOP-482-coupon-codes
claude
```

Ask: *Which ticket am I working on?*

## Limits

The hook runs before every prompt, so it must stay fast. Do not call a network service from it.

## Test

```bash
./test.sh
```
