#!/usr/bin/env bash
# Checks on an emulator that a phone-to-phone transfer sends the library and the app state and nothing else.
# It uninstalls the app and uses sample files only. Usage: scripts/check-transfer.sh emulator-NNNN
#
# Android 11 and later: what was sent is restored into a debug build of the same app ID with no backup rules,
# because a restore into the same rules on one device applies the cloud rules (plan, P10). Android 10: that restore
# fails on the emulator, so the stored archive is listed instead (needs an image that allows adb root).
# It does not show that a real two-phone transfer works.
set -euo pipefail
cd "$(dirname "$0")/.."

serial="${1:-}"
[[ "$serial" == emulator-* ]] || { echo "Give an emulator's serial (emulator-NNNN). Never a phone." >&2; exit 1; }
adb="${ANDROID_HOME:?Set ANDROID_HOME}/platform-tools/adb"
run() { "$adb" -s "$serial" "$@"; }
on_device() { run shell "$@" </dev/null | tr -d '\r'; }
# Android 10 sets only the second of these.
[ "$(on_device getprop ro.boot.qemu)$(on_device getprop ro.kernel.qemu)" != "" ] ||
  { echo "$serial is not an emulator." >&2; exit 1; }

app=com.izzatismail.visi
d2d=com.google.android.gms/.backup.migrate.service.D2dTransport
google=com.google.android.gms/.backup.BackupTransportService
apk=app/build/outputs/apk/debug/app-debug.apk
work="$(mktemp -d)"
api="$(on_device getprop ro.build.version.sdk)"

echo "Building the receiver without rules, then the app."
./gradlew --no-daemon -q -PvisiTransferReceiver=true :app:assembleDebug
cp "$apk" "$work/receiver.apk"
./gradlew --no-daemon -q :app:assembleDebug
cp "$apk" "$work/app.apk"

# How the emulator was, to put it back however this ends.
transport="$(on_device bmgr list transports | sed -n 's/^ *\* //p')"
backups="$(on_device bmgr enabled)"
rooted=
unroot() {
  [ -n "$rooted" ] || return 0
  run unroot >/dev/null
  run wait-for-device
  rooted=
}
finish() {
  unroot || true
  on_device pm uninstall "$app" >/dev/null 2>&1 || true
  on_device settings delete secure backup_enable_d2d_test_mode >/dev/null 2>&1 || true
  [ -z "$transport" ] || on_device bmgr transport "$transport" >/dev/null 2>&1 || true
  case "$backups" in
    *disabled*) on_device bmgr enable false >/dev/null 2>&1 || true ;;
  esac
  rm -rf "$work"
}
trap finish EXIT

on_device pm uninstall "$app" >/dev/null 2>&1 || true
on_device bmgr enable true >/dev/null
on_device settings put secure backup_enable_d2d_test_mode 1 >/dev/null
on_device bmgr transport "$d2d" >/dev/null
on_device bmgr init "$d2d" >/dev/null
on_device bmgr wipe "$d2d" "$app" >/dev/null

run install -t "$work/app.apk" >/dev/null
# The app writes its first document when it opens.
on_device am start -W -n "$app/.MainActivity" >/dev/null
sleep 3
photo="files/library/photos/$(printf '1%.0s' {1..64}).jpg"
for file in "$photo" files/state/state.json files/thumbs/sample files/widget/sample no_backup/sample \
  cache/sample databases/sample shared_prefs/sample.xml; do
  on_device "run-as $app sh -c 'mkdir -p $(dirname "$file") && echo sample > $file'"
done
on_device "run-as $app ls files/library/library.json" >/dev/null

echo "Backing up on API $api as a phone-to-phone transfer."
on_device bmgr backupnow "$app" | tail -2

expected="$(printf '%s\n' files/library/library.json "$photo" files/state/state.json | LC_ALL=C sort)"
if [ "$api" -le 29 ]; then
  [ "$(on_device id -u)" = 0 ] || rooted=yes
  run root >/dev/null
  run wait-for-device
  archive="/data/data/com.google.android.gms/files/migrate_dir/d2d_backup_data/${app}_temp"
  # The stored file has no end marker, so tar lists every entry and then reports a read error.
  found="$(on_device "tar -tvf $archive 2>/dev/null || true" | grep -v '^d' | awk '{print $NF}' |
    grep -v '/_manifest$' | sed "s,^apps/$app/f/,files/," | LC_ALL=C sort)"
  unroot
else
  on_device pm uninstall "$app" >/dev/null
  # Google's documented steps: select the cloud transport again, then installing restores the transfer data.
  on_device bmgr transport "$google" >/dev/null
  run install -t "$work/receiver.apk" >/dev/null
  sleep 20
  found="$(on_device run-as "$app" find . -type f |
    sed 's,^\./,,' | grep -v -e '^code_cache/' -e 'profileInstall' -e 'profileinstaller' | LC_ALL=C sort)"
fi

if [ "$found" != "$expected" ]; then
  printf 'FAIL: the transfer holds\n%s\nand should hold\n%s\n' "${found:-nothing}" "$expected" >&2
  exit 1
fi
printf 'The transfer holds exactly:\n%s\n' "$found"
