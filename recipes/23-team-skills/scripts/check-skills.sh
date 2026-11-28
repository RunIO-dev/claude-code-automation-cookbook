#!/usr/bin/env bash
# Validates the skills of a project or plugin without starting
# Claude Code: SKILL.md present, frontmatter on line 1, a usable
# description, no unknown field names, and links that resolve.
# Usage: tests/check-skills.sh <dir>   (looks for SKILL.md below it)
FIELDS="name description when_to_use argument-hint arguments
 disable-model-invocation user-invocable allowed-tools
 disallowed-tools model effort context agent background hooks paths
 shell metadata license compatibility"
status=0
bad() { echo "  $1"; status=1; }
mapfile -t files < <(find "$1" -name SKILL.md \
  -not -path '*/node_modules/*')
[ ${#files[@]} -gt 0 ] || { echo "no SKILL.md below $1"; exit 1; }
for file in "${files[@]}"; do
  dir=$(dirname "$file")
  [ "$(head -n 1 "$file")" = "---" ] ||
    { bad "$file: frontmatter must start on line 1"; continue; }
  front=$(awk 'NR > 1 && /^---$/ { exit } NR > 1' "$file")
  while IFS= read -r key; do
    case " $(echo $FIELDS) " in *" $key "*) ;; *)
      bad "$file: unknown field '$key'" ;; esac
  done < <(sed -n 's/^\([A-Za-z_-]*\):.*/\1/p' <<<"$front")
  description=$(sed -n 's/^description: *//p' <<<"$front")
  [ ${#description} -ge 30 ] || bad "$file: description too short"
  [ ${#description} -le 1536 ] || bad "$file: description over 1,536"
  name=$(sed -n 's/^name: *//p' <<<"$front")
  name=${name:-$(basename "$dir")}
  [[ "$name" =~ ^[a-z0-9][a-z0-9-]*$ ]] || bad "$file: name '$name'"
  # Relative Markdown links must point at files in the skill folder.
  while IFS= read -r link; do
    [ -e "$dir/$link" ] || bad "$file: link to missing file '$link'"
  done < <(grep -oE '\]\([^)#:]+\)' "$file" | sed 's/^](//; s/)$//')
done
exit $status
