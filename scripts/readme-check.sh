#!/bin/bash
# Refuses a release when the README lacks the basics (D454, K1056). Run first in a plugin's release workflow, so a v* tag
# fails before it builds a jar. Usage: scripts/readme-check.sh [README.md]
# Needs: a "# Name" title on line 1; one plain line saying what it is; a "**Status:**" line; and "Install", "Commands" and
# "License" headings, each with text under it (a plugin with no commands says so under Commands). No {{placeholders}} left.
f="${1:-README.md}"
[ -f "$f" ] || { echo "README check: $f not found, so the README basics can't be checked. Refusing the release."; exit 1; }
miss=()
head -n 1 "$f" | grep -Eq '^# +[^ ]' || miss+=("a title on the first line, like \"# Name\"")
# First line of text after the title (before the first ## heading) that isn't blank, a heading, an image, a badge, a table row or the Status line.
one=$(awk '/^##/ {exit} NR>1 && !/^[[:space:]]*$/ && !/^(#|!|\[!|\||\*\*Status)/ {print; exit}' "$f")
[ "${#one}" -ge 10 ] || miss+=("a one-line description of what it is, right under the title")
grep -Eq '^\*\*Status:\*\* *[^ ]' "$f" || miss+=("a \"**Status:** ...\" line")
# has_section REGEX: a ## or ### heading matching it, followed by some text before the next heading.
has_section() {
  awk -v re="$(echo "$1" | tr 'A-Z' 'a-z')" '/^##+ /{ if (hit && body) exit; hit = (tolower($0) ~ "^##+ +(" re ")") ; body=0; next }
                   hit && !/^[[:space:]]*$/ {body=1} END{ exit !(hit && body) }' "$f"
}
has_section 'Install' || miss+=("an \"Install\" section with text under it")
has_section 'Commands?' || miss+=("a \"Commands\" section with text under it (say \"None\" if there are none)")
has_section 'Licen[sc]e' || miss+=("a \"License\" section with text under it")
grep -q '{{' "$f" && miss+=("the {{placeholders}} replaced")
if [ "${#miss[@]}" -gt 0 ]; then
  echo "README check failed: $f is missing:"; printf '  - %s\n' "${miss[@]}"; echo "Fix the README, then tag again. Refusing the release."; exit 1
fi
echo "README check: ok"
