#!/usr/bin/env bash
# Prints a Markdown table of every skill in the repository, for the
# README. Run it from the repository root.
echo "| Skill | Where it loads | Who starts it | What it does |"
echo "|-------|----------------|---------------|--------------|"
find . -name SKILL.md -not -path '*/node_modules/*' | sort |
while IFS= read -r file; do
  front=$(awk 'NR > 1 && /^---$/ { exit } NR > 1' "$file")
  field() { sed -n "s/^$1: *//p" <<<"$front"; }
  dir=$(dirname "$file")
  name=$(field name)
  name=${name:-$(basename "$dir")}
  scope=${dir%/.claude/skills/*}
  scope=${scope#./}
  [ "$scope" = "." ] && scope="whole repository"
  who="you (\`/$name\`) or Claude"
  [ "$(field disable-model-invocation)" = true ] &&
    who="you (\`/$name\`)"
  [ "$(field user-invocable)" = false ] && who="Claude"
  what=$(field description | sed 's/\. .*/./')
  echo "| \`$name\` | $scope | $who | $what |"
done
