#!/usr/bin/env bash
# Compares a built app with privacy-allowlist.json: usage texts of every bundle inside it, entitlements, ways
# in from outside (including App Intents), embedded extensions and App Clips, minimum iOS version and languages. Needs a simulator build, which carries its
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
name_of = lambda path: path.relative_to(app).as_posix()
languages = {folder.stem for folder in app.glob("*.lproj")} - {"Base"}
if languages != {"en", "ms"}:
    problems.append(f"the app must carry exactly en and ms, has {sorted(languages)}")

def keys_in(value):
    """Every dictionary key at any depth."""
    if isinstance(value, dict):
        for key, inner in value.items():
            yield key
            yield from keys_in(inner)
    elif isinstance(value, list):
        for inner in value:
            yield from keys_in(inner)


# P12: reading the photo library is refused in every property list and text table, whatever is listed.
tables = {path for pattern in ("*.plist", "*.strings", "*.loctable") for path in app.rglob(pattern)}
for path in sorted(tables):
    if PHOTO_READ in keys_in(load(path)):
        problems.append(f"{name_of(path)}: reading the photo library is never allowed: {PHOTO_READ}")

# The app, and each folder inside it with its own Info.plist or InfoPlist.strings, such as an extension.
bundles = {app} | {path.parent for path in app.rglob("Info.plist")}
bundles |= {path.parent.parent for path in app.rglob("*.lproj/InfoPlist.strings")}
for bundle in sorted(bundles):
    own = load(bundle / "Info.plist") if (bundle / "Info.plist").is_file() else {}
    localized = {}
    for language in ("en", "ms"):
        path = bundle / f"{language}.lproj/InfoPlist.strings"
        localized[language] = load(path) if path.is_file() else {}
    usage = {key for path in bundle.glob("*.lproj/InfoPlist.strings") for key in load(path)} | set(own)
    where = "" if bundle == app else f"{name_of(bundle)}: "
    for key in sorted(key for key in usage if key.endswith("UsageDescription") and key != PHOTO_READ):
        if key not in approved["usage"]:
            problems.append(f"{where}usage text not in the approved list: {key}")
            continue
        wording = approved["usage"][key]
        if own.get(key) != wording["en"]:
            problems.append(f"{where}{key}: the Info.plist text is not the approved English wording")
        if localized["en"].get(key, own.get(key)) != wording["en"]:
            problems.append(f"{where}{key}: the English text is not the approved wording")
        if localized["ms"].get(key) != wording["ms"]:
            problems.append(f"{where}{key}: the Malay text is missing or not the approved wording")

for key in REACHABLE:
    if key in info and key not in approved["infoPlistKeys"]:
        problems.append(f"Info.plist key not in the approved list: {key}")

# Anything in the folders for embedded bundles, and any app or extension elsewhere or nested in another one.
folders = ("PlugIns", "Extensions", "Watch", "XPCServices", "AppClips")
embedded = {path for folder in folders for path in app.rglob(f"{folder}/*")}
embedded |= {path for suffix in ("app", "appex", "xpc") for path in app.rglob(f"*.{suffix}")}
for path in sorted(embedded):
    if name_of(path) not in approved["embedded"]:
        problems.append(f"embedded bundle not in the approved list: {name_of(path)}")

# App Intents let Siri, Shortcuts and Spotlight act in the app. Xcode lists them in this metadata.
for folder in sorted(app.rglob("Metadata.appintents")):
    try:
        data = json.loads((folder / "extract.actionsdata").read_text(encoding="utf-8"))
        intents = sorted({name for kind in ("actions", "entities", "queries") for name in data.get(kind, {})})
    except (OSError, ValueError, AttributeError, TypeError):
        problems.append(f"{name_of(folder)}: the App Intents metadata cannot be read")
        continue
    for intent in intents:
        if intent not in approved["appIntents"]:
            problems.append(f"{name_of(folder)}: App Intents item not in the approved list: {intent}")

executables = [app / info["CFBundleExecutable"]]
executables += [
    path / load(path / "Info.plist")["CFBundleExecutable"]
    for path in sorted(embedded)
    if path.suffix in (".app", ".appex", ".xpc")
]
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
