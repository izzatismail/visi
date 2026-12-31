#!/usr/bin/env bash
# Compares a built app with privacy-allowlist.json: usage texts, entitlements, ways in from outside,
# embedded extensions, minimum iOS version and languages. Needs a simulator build, which carries its
# entitlements inside the executable.
# Usage: scripts/check-entitlements.sh [Visi.app] [allowlist]
# Default app: the Release simulator build made with -derivedDataPath build.
set -euo pipefail
cd "$(dirname "$0")/.."

app="${1:-build/Build/Products/Release-iphonesimulator/Visi.app}"
allowlist="${2:-privacy-allowlist.json}"
[ -f "$app/Info.plist" ] || { echo "No app at $app. Build the release first." >&2; exit 1; }

python3 - "$app" "$allowlist" <<'PY'
import json
import plistlib
import re
import subprocess
import sys
from pathlib import Path

app, approved = Path(sys.argv[1]), json.loads(Path(sys.argv[2]).read_text(encoding="utf-8"))
# Never allowed, even if listed: Visi does not read the photo library (P12).
PHOTO_READ = "NSPhotoLibraryUsageDescription"
# Info.plist keys that let something outside reach the app, or let the app do more on its own.
REACHABLE = (
    "BGTaskSchedulerPermittedIdentifiers",
    "CFBundleDocumentTypes",
    "CFBundleURLTypes",
    "LSApplicationQueriesSchemes",
    "LSSupportsOpeningDocumentsInPlace",
    "NSAppTransportSecurity",
    "NSBonjourServices",
    "NSUbiquitousContainers",
    "NSUserActivityTypes",
    "UIBackgroundModes",
    "UIFileSharingEnabled",
    "UTExportedTypeDeclarations",
)
# Added by Xcode to every signed build; they grant nothing.
AUTOMATIC = {"application-identifier", "com.apple.developer.team-identifier"}
MINIMUM = "26.0"
problems = []


def load(path):
    """Reads any property list, including the old text form that compiled .strings files may use."""
    data = path.read_bytes()
    try:
        return plistlib.loads(data)
    except plistlib.InvalidFileException:
        converted = subprocess.run(
            ["plutil", "-convert", "xml1", "-o", "-", str(path)], capture_output=True, check=True
        )
        return plistlib.loads(converted.stdout)


info = load(app / "Info.plist")
if info.get("MinimumOSVersion") != MINIMUM:
    problems.append(f"MinimumOSVersion must be {MINIMUM}, is {info.get('MinimumOSVersion')}")
if info.get("CFBundleDevelopmentRegion") != "en":
    problems.append("the fallback language must be English (GEN-2)")
languages = {folder.stem for folder in app.glob("*.lproj")} - {"Base"}
if languages != {"en", "ms"}:
    problems.append(f"the app must carry exactly en and ms, has {sorted(languages)}")

localized = {}
for language in ("en", "ms"):
    path = app / f"{language}.lproj/InfoPlist.strings"
    localized[language] = load(path) if path.is_file() else {}

usage = {key for table in (info, *localized.values()) for key in table if key.endswith("UsageDescription")}
for key in sorted(usage):
    if key == PHOTO_READ:
        problems.append(f"reading the photo library is never allowed: {key}")
    elif key not in approved["usage"]:
        problems.append(f"usage text not in the approved list: {key}")
    else:
        wording = approved["usage"][key]
        if info.get(key) != wording["en"]:
            problems.append(f"{key}: the Info.plist text is not the approved English wording")
        if localized["en"].get(key, info.get(key)) != wording["en"]:
            problems.append(f"{key}: the English text is not the approved wording")
        if localized["ms"].get(key) != wording["ms"]:
            problems.append(f"{key}: the Malay text is missing or not the approved wording")

for key in REACHABLE:
    if key in info and key not in approved["infoPlistKeys"]:
        problems.append(f"Info.plist key not in the approved list: {key}")

embedded = [path for folder in ("PlugIns", "Extensions", "Watch", "XPCServices") for path in app.glob(f"{folder}/*")]
for path in sorted(embedded):
    name = path.relative_to(app).as_posix()
    if name not in approved["embedded"]:
        problems.append(f"embedded bundle not in the approved list: {name}")

executables = [app / info["CFBundleExecutable"]]
executables += [path / load(path / "Info.plist")["CFBundleExecutable"] for path in embedded if path.suffix == ".appex"]
for executable in executables:
    found = re.findall(rb"<\?xml[^\x00]*?</plist>", executable.read_bytes())
    if not found:
        problems.append(f"{executable.name}: no entitlements found; check a simulator build")
    keys = {key for blob in found for key in plistlib.loads(blob)}
    for key in sorted(keys - AUTOMATIC - set(approved["entitlements"])):
        problems.append(f"{executable.name}: entitlement not in the approved list: {key}")

for problem in problems:
    print(f"FAIL: {problem}")
if problems:
    sys.exit(1)
print("The built app asks for and exposes nothing outside the approved list.")
PY
