#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
fail() { echo "FAIL: $1"; exit 1; }
p=shop-toolkit
jq -e '.name == "shop-toolkit" and (.author.name | length > 0)' \
  $p/.claude-plugin/plugin.json >/dev/null || fail "manifest"
[ "$(ls -A $p/.claude-plugin)" = "plugin.json" ] ||
  fail "only plugin.json belongs in .claude-plugin"
bash ../../tests/check-skills.sh $p || fail "plugin skill invalid"
bash ../../tests/check-agents.sh $p || fail "plugin agent invalid"
# Every script a hook names must exist in the plugin.
while IFS= read -r cmd; do
  script=${cmd//\"/}
  script=${script//\$\{CLAUDE_PLUGIN_ROOT\}/$p}
  [ -f "$script" ] || fail "hook script missing: $script"
done < <(jq -r '.hooks[][].hooks[].command' $p/hooks/hooks.json)
# The plugin must carry the tested versions of its components.
cmp -s $p/skills/commit-message/SKILL.md \
  ../19-first-skill/.claude/skills/commit-message/SKILL.md ||
  fail "skill differs from recipe 19, run build-plugin.sh"
cmp -s $p/agents/code-reviewer.md \
  ../11-code-reviewer/.claude/agents/code-reviewer.md ||
  fail "agent differs from recipe 11, run build-plugin.sh"
cmp -s $p/scripts/check-file.sh \
  ../09-check-changed-files/.claude/hooks/check-file.sh ||
  fail "hook script differs from recipe 09, run build-plugin.sh"
echo "PASS 25-plugin"
