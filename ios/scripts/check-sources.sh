#!/usr/bin/env bash
# No logging of content; no networking outside Data/Backup; VisiDomain imports Foundation only;
# no team ID in a committed file. Usage: scripts/check-sources.sh [ios folder]
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"

logging='(^|[^A-Za-z0-9_])(print|debugPrint|dump|NSLog|os_log)[[:space:]]*\(|(^|[^A-Za-z0-9_])Logger[[:space:]]*\(|import[[:space:]]+(os|OSLog)([.[:space:]]|$)|FileHandle\.standard(Output|Error)'
networking='import[[:space:]]+(Network|CFNetwork|WebKit|CloudKit|SafariServices)([.[:space:]]|$)|URLSession|URLRequest|NWConnection|NWListener|NWPathMonitor|WKWebView|AsyncImage|CFStream|CKContainer'
import_line='^[[:space:]]*(@[A-Za-z_()]+[[:space:]]+)*((public|package|internal|private|fileprivate)[[:space:]]+)?import[[:space:]]'
foundation='import[[:space:]]+((struct|class|enum|protocol|func|var|let|typealias)[[:space:]]+)?Foundation([.[:space:]]|$)'

sources=()
for directory in Visi/Visi Visi/VisiWidget VisiKit/Sources; do
  [ -d "$directory" ] && sources+=("$directory")
done
[ "${#sources[@]}" -gt 0 ] || { echo "No source folders found." >&2; exit 1; }

status=0
while IFS= read -r -d '' file; do
  if grep -HnE "$logging" "$file"; then
    echo "FAIL: logging: $file"
    status=1
  fi
  case "$file" in
    */Data/Backup/*) ;;
    *)
      if grep -HnE "$networking" "$file"; then
        echo "FAIL: networking outside Data/Backup: $file"
        status=1
      fi
      ;;
  esac
  case "$file" in
    VisiKit/Sources/VisiDomain/*)
      if grep -E "$import_line" "$file" | grep -vE "$foundation"; then
        echo "FAIL: VisiDomain may import Foundation only: $file"
        status=1
      fi
      ;;
  esac
done < <(find "${sources[@]}" -type f -name '*.swift' -print0)

for file in Visi/Visi.xcodeproj/project.xcproj *.xcconfig; do
  case "$file" in Local.xcconfig) continue ;; esac
  if [ -f "$file" ] && grep -vE '^[[:space:]]*//' "$file" | grep -qE 'DEVELOPMENT_TEAM|legacy-team-id'; then
    echo "FAIL: a team ID setting is in a committed file; move it to Local.xcconfig: $file"
    status=1
  fi
done

[ "$status" -eq 0 ] && echo "No logging, networking, imports or team IDs where they are not allowed."
exit "$status"
