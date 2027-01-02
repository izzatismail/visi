#!/usr/bin/env bash
# No logging of content (one debug-only file excepted); no networking outside Data/Backup; VisiDomain imports Foundation only;
# no team ID in a committed file. Usage: scripts/check-sources.sh [ios folder]
# This is a pattern check: it looks for known names in the source text. It is not proof that the app
# does no logging or networking; other ways of doing either are not found.
set -euo pipefail
cd "${1:-$(dirname "$0")/..}"

logging='(^|[^A-Za-z0-9_])(print|debugPrint|dump|NSLog|os_log)[[:space:]]*\(|(^|[^A-Za-z0-9_])Logger[[:space:]]*\(|import[[:space:]]+(os|OSLog)([.[:space:]]|$)|FileHandle\.standard(Output|Error)'
frameworks='Network|NetworkExtension|CFNetwork|MultipeerConnectivity|WebKit|CloudKit|SafariServices|AuthenticationServices|LinkPresentation|GameKit'
networking="import[[:space:]]+((struct|class|enum|protocol|func|var|let|typealias)[[:space:]]+)?($frameworks)"'([.;[:space:]]|$)'
networking+='|URLSession|URLRequest|NSURLConnection|NWConnection|NWListener|NWPathMonitor|WKWebView|AsyncImage|CFStream|CKContainer'
# BSD sockets, a web address written in a string, and loading the contents of an address made from a string.
networking+='|(^|[^A-Za-z0-9_.])(socket|getaddrinfo)[[:space:]]*\(|"[[:space:]]*(https?|wss?|ftp)://'
networking+='|contentsOf(URL)?:[[:space:]]*(NS)?URL[[:space:]]*\([[:space:]]*string:'
import_line='^[[:space:]]*(@[A-Za-z_()]+[[:space:]]+)*((public|package|internal|private|fileprivate)[[:space:]]+)?import[[:space:]]'
foundation='import[[:space:]]+((struct|class|enum|protocol|func|var|let|typealias)[[:space:]]+)?Foundation([.[:space:]]|$)'

# The one file that may log, and only in debug builds.
debug_log_file=Visi/Visi/Data/SavedWithoutSync.swift

sources=()
for directory in Visi/Visi Visi/VisiWidget VisiKit/Sources; do
  [ -d "$directory" ] && sources+=("$directory")
done
[ "${#sources[@]}" -gt 0 ] || { echo "No source folders found." >&2; exit 1; }

status=0
while IFS= read -r -d '' file; do
  if [ "$file" = "$debug_log_file" ]; then
    # The debug-only code of ADR-003, P3 step 5: everything outside `#if DEBUG` is still checked.
    found=$(awk '/^[[:space:]]*#if DEBUG[[:space:]]*$/ { debug = 1; next }
      /^[[:space:]]*#(else|elseif|endif)/ { debug = 0 } !debug' "$file" | grep -nE "$logging" || true)
  else
    found=$(grep -HnE "$logging" "$file" || true)
  fi
  if [ -n "$found" ]; then
    echo "$found"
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

# Every settings file at any depth. In a repository that is what git tracks or would add, so the ignored
# Local.xcconfig is left out unless it has been committed. Elsewhere it is every file but that one.
settings_files() {
  printf '%s\0' Visi/Visi.xcodeproj/project.xcproj
  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git ls-files -z --cached --others --exclude-standard -- '*.xcconfig'
  else
    find . -type f -name '*.xcconfig' ! -name Local.xcconfig ! -path './build/*' -print0
  fi
}

while IFS= read -r -d '' file; do
  if [ -f "$file" ] && grep -vE '^[[:space:]]*//' "$file" | grep -qE 'DEVELOPMENT_TEAM|legacy-team-id'; then
    echo "FAIL: a team ID setting is in a committed file; move it to Local.xcconfig: $file"
    status=1
  fi
done < <(settings_files)

[ "$status" -eq 0 ] && echo "Pattern check passed: no known logging, networking, import or team ID pattern where it is not allowed."
exit "$status"
