#!/usr/bin/env bash
# No log calls outside the debug source set; no networking outside data/backup.
# Usage: scripts/check-sources.sh [android folder]
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"

logging='android\.util\.Log|(^|[^A-Za-z0-9_])Log\.(v|d|i|w|e|wtf|println)[[:space:]]*\(|(^|[^A-Za-z0-9_])(println|print)[[:space:]]*\(|printStackTrace|Timber\.|java\.util\.logging|System\.(out|err)'
networking='java\.net\.|javax\.net\.|okhttp|android\.net\.(ConnectivityManager|Network|http)|android\.webkit|DownloadManager'

# Every source set of every module, found on disk so a new module cannot be missed. Only the debug and test
# source sets are left out; they are not in the release build.
sources=()
while IFS= read -r -d '' src; do
  for directory in "$src"/*/; do
    case "$(basename "$directory")" in
      debug | test* | androidTest*) ;;
      *) [ -d "$directory" ] && sources+=("${directory%/}") ;;
    esac
  done
done < <(find . \( -name build -o -name '.?*' \) -prune -o -type d -name src -prune -print0)
[ "${#sources[@]}" -gt 0 ] || { echo "No source folders found." >&2; exit 1; }

status=0
while IFS= read -r -d '' file; do
  if grep -HnE "$logging" "$file"; then
    echo "FAIL: log call outside the debug source set: $file"
    status=1
  fi
  case "$file" in
    */data/backup/*) ;;
    *)
      if grep -HnE "$networking" "$file"; then
        echo "FAIL: networking outside data/backup: $file"
        status=1
      fi
      ;;
  esac
done < <(find "${sources[@]}" -type f \( -name '*.kt' -o -name '*.java' \) -print0)

[ "$status" -eq 0 ] && echo "No log calls or networking where they are not allowed."
exit "$status"
