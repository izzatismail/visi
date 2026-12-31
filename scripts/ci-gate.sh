#!/usr/bin/env bash
# Fails unless every platform job that was needed ran and passed. Reads the job results from the environment.
set -euo pipefail

status=0
if [ "${CHANGES_RESULT:-}" != success ]; then
  echo "FAIL: the changed-platform job did not succeed (${CHANGES_RESULT:-no result})"
  status=1
fi

check() {
  local platform="$1" needed="$2" result="$3"
  case "$needed:$result" in
    true:success | false:success | false:skipped | false:not-built)
      echo "$platform: needed=$needed result=$result"
      ;;
    *)
      echo "FAIL: $platform: needed=${needed:-unknown} result=${result:-none}"
      status=1
      ;;
  esac
}

check android "${ANDROID_NEEDED:-}" "${ANDROID_RESULT:-}"
check ios "${IOS_NEEDED:-}" "${IOS_RESULT:-}"
exit "$status"
