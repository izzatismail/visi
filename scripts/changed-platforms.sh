#!/usr/bin/env bash
# Says which platforms a pull request touches. Usage: changed-platforms.sh <base commit> <head commit>
# With no arguments it reads file names from stdin, one a line. Prints android=true|false and ios=true|false.
set -euo pipefail

# The names are kept NUL-separated in a file: git quotes unusual names in its line output, and a quoted
# name starts with no platform folder. A file also lets a failing git stop the script.
list="$(mktemp)"
trap 'rm -f "$list"' EXIT
if [ "$#" -eq 2 ]; then
  git -c core.quotePath=false diff --no-renames --name-only -z "$1...$2" >"$list"
else
  tr '\n' '\0' >"$list"
fi

# shared/, scripts/ and .github/ can affect both apps, and so can the design system: the token tests of both
# apps read it.
for platform in android ios; do
  touched=false
  # The last name from stdin may have no separator after it.
  while IFS= read -r -d '' file || [ -n "$file" ]; do
    case "$file" in
      "$platform"/* | shared/* | scripts/* | .github/* | docs/02-design/DESIGN-SYSTEM.md) touched=true ;;
    esac
  done <"$list"
  echo "$platform=$touched"
done
