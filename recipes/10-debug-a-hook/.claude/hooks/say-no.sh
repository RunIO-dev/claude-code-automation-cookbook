#!/usr/bin/env bash
# A hook with a typical mistake: the decision is at the top level,
# so Claude Code ignores it. Used to demonstrate hook-trace.sh.
cat >/dev/null
echo '{"permissionDecision": "deny"}'
