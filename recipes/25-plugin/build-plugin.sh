#!/usr/bin/env bash
# Copies the components from their recipes into the plugin folder,
# so the plugin always ships what the recipes tested.
cd "$(dirname "$0")" || exit 1
p=shop-toolkit
cp ../19-first-skill/.claude/skills/commit-message/SKILL.md \
  $p/skills/commit-message/SKILL.md
cp ../11-code-reviewer/.claude/agents/code-reviewer.md $p/agents/
cp ../09-check-changed-files/.claude/hooks/check-file.sh $p/scripts/
chmod +x $p/scripts/*.sh
echo "Plugin updated in $p"
