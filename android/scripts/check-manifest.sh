#!/usr/bin/env bash
# Compares the merged release manifest with manifest-allowlist.txt and checks the backup settings.
# Run after `./gradlew :app:assembleRelease`. Usage: scripts/check-manifest.sh [manifest] [allowlist]
set -euo pipefail
cd "$(dirname "$0")/.."

manifest="${1:-app/build/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml}"
allowlist="${2:-manifest-allowlist.txt}"
[ -f "$manifest" ] || { echo "No manifest at $manifest. Build the release first." >&2; exit 1; }

python3 - "$manifest" "$allowlist" <<'PY'
import re
import sys
import xml.etree.ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
# Never allowed, even if listed: Visi does not read the photo library (P12).
PHOTO_READ = {
    "android.permission.READ_MEDIA_IMAGES",
    "android.permission.READ_MEDIA_VIDEO",
    "android.permission.READ_MEDIA_VISUAL_USER_SELECTED",
    "android.permission.READ_EXTERNAL_STORAGE",
    "android.permission.WRITE_EXTERNAL_STORAGE",
    "android.permission.MANAGE_EXTERNAL_STORAGE",
}
problems = []
root = ET.parse(sys.argv[1]).getroot()


def attr(element, name, default=None):
    return element.get(ANDROID + name, default)


def describe(element):
    """One intent filter part as text: its tag, every attribute and every child, in a fixed order."""
    values = sorted(
        "{}={}".format(key.replace(ANDROID, ""), re.sub(r"[\s%(),]", lambda match: f"%{ord(match[0]):02X}", value))
        for key, value in element.attrib.items()
    )
    text = element.tag + (f"({','.join(values)})" if values else "")
    children = sorted(describe(child) for child in element)
    return text + (f"[{' '.join(children)}]" if children else "")


found = set()
for element in root:
    if element.tag.startswith("uses-permission"):
        name = attr(element, "name")
        found.add(f"uses-permission {name}")
        if name in PHOTO_READ:
            problems.append(f"photo library permission is never allowed: {name}")
    elif element.tag == "permission":
        found.add(f"permission {attr(element, 'name')} {attr(element, 'protectionLevel', 'normal')}")

application = root.find("application")
if application is None:
    sys.exit("FAIL: no <application> in the manifest")
for element in application:
    if element.tag not in ("activity", "activity-alias", "service", "receiver", "provider"):
        continue
    name = attr(element, "name")
    exported = attr(element, "exported")
    if exported is None and (element.find("intent-filter") is not None or element.tag == "provider"):
        problems.append(f"{element.tag} {name} does not say whether it is exported")
    elif exported not in (None, "true", "false"):
        problems.append(f"{element.tag} {name}: exported must be a literal true or false")
    elif exported == "true":
        found.add(f"exported {element.tag} {name} {attr(element, 'permission', '-')}")
        # A filter decides what can reach the component, for example a link with a custom scheme.
        for intent_filter in element.findall("intent-filter"):
            own = describe(ET.Element("filter", intent_filter.attrib))[len("filter") :]
            parts = " ".join(sorted(describe(child) for child in intent_filter))
            found.add(f"intent-filter {name} {own + ' ' if own else ''}{parts}")

for name, wanted in (
    ("allowBackup", "true"),
    ("dataExtractionRules", "@xml/data_extraction_rules"),
    ("fullBackupContent", "@xml/backup_rules"),
):
    if attr(application, name) != wanted:
        problems.append(f"application android:{name} must be {wanted}, is {attr(application, name)}")
if attr(application, "backupAgent") is not None:
    problems.append("application declares a backup agent; ADR-006 uses rules only")
if attr(application, "debuggable") == "true":
    problems.append("the release build is debuggable")
if attr(application, "usesCleartextTraffic") not in (None, "false"):
    problems.append("application allows cleartext traffic (android:usesCleartextTraffic)")
# A config file can allow cleartext or trust other certificates, and none is approved. Approving one means
# extending this check to read its contents.
if attr(application, "networkSecurityConfig") is not None:
    problems.append("application declares a network security config; none is approved")

with open(sys.argv[2], encoding="utf-8") as handle:
    approved = {" ".join(line.split()) for line in handle if line.strip() and not line.startswith("#")}
problems += [f"not in the approved list: {entry}" for entry in sorted(found - approved)]
problems += [f"approved but not in the build: {entry}" for entry in sorted(approved - found)]

for problem in problems:
    print(f"FAIL: {problem}")
if problems:
    sys.exit(1)
print(f"Manifest matches the approved list ({len(approved)} entries); backup settings are in place.")
PY
