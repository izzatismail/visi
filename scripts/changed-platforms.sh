#!/usr/bin/env bash
# Says which platforms a pull request touches. Usage: changed-platforms.sh <base commit> <head commit>
# With no arguments it reads file names from stdin, one a line. Prints android=true|false and ios=true|false.
set -euo pipefail

if [ "$#" -eq 2 ]; then
  files="$(git diff --no-renames --name-only "$1...$2")"
else
  files="$(cat)"
fi

# shared/, scripts/ and .github/ can affect both apps.
for platform in android ios; do
  if grep -qE "^($platform|shared|scripts|\.github)/" <<<"$files"; then
    echo "$platform=true"
  else
    echo "$platform=false"
  fi
done
