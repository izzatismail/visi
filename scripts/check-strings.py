#!/usr/bin/env python3
"""Checks on-screen text (GEN-1): English and Malay complete on each platform, and equal between platforms.

Android: res/values/strings.xml (English) and res/values-ms/strings.xml.
iOS: every *.xcstrings String Catalog under ios/. Both platforms use the same keys.
Without an ios/ folder only Android is checked, and the output says so.
"""

import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

LANGUAGES = {"en": "values", "ms": "values-ms"}
# %1$s, %s, %d (Android) and %1$@, %@, %lld (iOS) stand for the same thing.
PLACEHOLDER = re.compile(r"%(\d+\$)?(?:lld|ld|d|s|@)")


def normalise(text):
    """One form for both platforms: placeholders numbered and typeless."""
    count = 0

    def replace(match):
        nonlocal count
        count += 1
        return "{" + (match.group(1) or f"{count}$").rstrip("$") + "}"

    return PLACEHOLDER.sub(replace, text).replace("%%", "%")


def android_text(raw):
    """Undoes Android resource escaping."""
    raw = raw.strip()
    if len(raw) >= 2 and raw.startswith('"') and raw.endswith('"'):
        raw = raw[1:-1]
    else:
        raw = re.sub(r"\s+", " ", raw)
    escapes = {"n": "\n", "t": "\t"}
    return re.sub(
        r"\\(u[0-9a-fA-F]{4}|.)",
        lambda m: chr(int(m.group(1)[1:], 16)) if len(m.group(1)) > 1 else escapes.get(m.group(1), m.group(1)),
        raw,
    )


def read_android(res, problems):
    """Returns {language: {key: text}}, leaving out translatable="false" strings."""
    texts = {}
    fixed = set()
    for language, folder in LANGUAGES.items():
        texts[language] = {}
        files = sorted((res / folder).glob("*.xml"))
        for path in files:
            for element in ET.parse(path).getroot():
                if element.tag in ("plurals", "string-array"):
                    problems.append(f"Android {folder}: <{element.tag}> is not supported by this check yet")
                if element.tag != "string":
                    continue
                key = element.get("name")
                if element.get("translatable") == "false":
                    fixed.add(key)
                    continue
                if key in texts[language]:
                    problems.append(f"Android {folder}: {key} appears twice")
                texts[language][key] = android_text("".join(element.itertext()))
    for key in sorted(fixed & set(texts["ms"])):
        problems.append(f"Android values-ms: {key} is marked translatable=false but has a Malay text")
    return texts


def read_ios(catalogs, problems):
    texts = {language: {} for language in LANGUAGES}
    for path in catalogs:
        catalog = json.loads(path.read_text(encoding="utf-8"))
        source = catalog.get("sourceLanguage", "en")
        for key, entry in catalog.get("strings", {}).items():
            if entry.get("shouldTranslate") is False:
                continue
            localizations = entry.get("localizations", {})
            for language in LANGUAGES:
                localization = localizations.get(language, {})
                unit = localization.get("stringUnit")
                if "variations" in localization or "substitutions" in localization:
                    problems.append(f"iOS {language}: {key} uses variations, not supported by this check yet")
                elif unit and unit.get("state") == "translated":
                    texts[language][key] = unit.get("value", "")
                elif unit:
                    problems.append(f"iOS {language}: {key} is not marked translated")
                elif language != source:
                    texts[language].setdefault(key, None)
                else:
                    problems.append(f"iOS {language}: {key} has no text")
    return {language: {k: v for k, v in values.items() if v is not None} for language, values in texts.items()}


def check_complete(platform, texts, problems):
    keys = set().union(*texts.values())
    for language in LANGUAGES:
        for key in sorted(keys - set(texts[language])):
            problems.append(f"{platform} {language}: {key} is missing")
        for key, text in sorted(texts[language].items()):
            if not text.strip():
                problems.append(f"{platform} {language}: {key} is empty")
    for key in sorted(set(texts["en"]) & set(texts["ms"])):
        english, malay = (sorted(re.findall(r"\{\d+\}", normalise(texts[lang][key]))) for lang in ("en", "ms"))
        if english != malay:
            problems.append(f"{platform}: {key} has different placeholders in English and Malay")


def check(root):
    """Returns (problems, notes) for the repository at root."""
    problems, notes = [], []
    android = read_android(root / "android/app/src/main/res", problems)
    if not android["en"]:
        problems.append("Android: no strings found")
    check_complete("Android", android, problems)

    catalogs = sorted((root / "ios").rglob("*.xcstrings"))
    catalogs = [path for path in catalogs if path.name != "InfoPlist.xcstrings"]
    if not catalogs:
        if (root / "ios").is_dir():
            problems.append("iOS: no String Catalog found")
        else:
            notes.append("There is no ios/ folder: Android and iOS wording NOT compared.")
        return problems, notes
    ios = read_ios(catalogs, problems)
    check_complete("iOS", ios, problems)
    for language in LANGUAGES:
        for key in sorted(set(android[language]) ^ set(ios[language])):
            where = "iOS" if key in android[language] else "Android"
            problems.append(f"{language}: {key} is missing on {where}")
        for key in sorted(set(android[language]) & set(ios[language])):
            if normalise(android[language][key]) != normalise(ios[language][key]):
                problems.append(f"{language}: {key} is worded differently on Android and iOS")
    notes.append(f"Compared Android with {len(catalogs)} iOS String Catalog(s).")
    return problems, notes


def main():
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
    problems, notes = check(root)
    for note in notes:
        print(note)
    for problem in problems:
        print(f"FAIL: {problem}")
    if problems:
        return 1
    print("On-screen text check passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
