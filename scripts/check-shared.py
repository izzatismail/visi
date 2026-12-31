#!/usr/bin/env python3
"""Checks that the shared fonts, themes, artwork and animations are the approved files, by SHA-256.

The approved list is shared/checksums.sha256, in `shasum -a 256` form with paths relative to shared/. Every file
in the checked folders must be listed with its checksum, and every listed file must exist. A change to one of
these files is a change to the list too, so it shows in review. shared/fixtures is not checked: it grows with
the rules.
"""

import hashlib
import re
import sys
from pathlib import Path

FOLDERS = ("fonts", "themes", "artwork", "animations")
LIST = "checksums.sha256"
LINE = re.compile(r"([0-9a-f]{64}) [ *](.+)")
# Written by macOS when a folder is opened; ignored by git, so never shipped from a clean checkout.
IGNORED = {".DS_Store"}


def read_list(path, problems):
    approved = {}
    if not path.is_file():
        problems.append(f"shared/{LIST} is missing")
        return approved
    for number, line in enumerate(path.read_text(encoding="utf-8").splitlines(), start=1):
        if not line or line.startswith("#"):
            continue
        match = LINE.fullmatch(line)
        if not match:
            problems.append(f"shared/{LIST} line {number} is not '<sha256>  <path>'")
            continue
        digest, name = match.groups()
        parts = name.split("/")
        if parts[0] not in FOLDERS or ".." in parts:
            problems.append(f"shared/{LIST} line {number}: {name} is outside the checked folders")
        elif name in approved:
            problems.append(f"shared/{LIST}: {name} is listed twice")
        else:
            approved[name] = digest
    return approved


def check(root):
    """Returns the problems found in the repository at root."""
    problems = []
    shared = root / "shared"
    approved = read_list(shared / LIST, problems)
    found = set()
    for folder in FOLDERS:
        top = shared / folder
        if top.is_symlink():
            problems.append(f"shared/{folder} is a link")
            continue
        for path in sorted(top.rglob("*")):
            name = path.relative_to(shared).as_posix()
            if path.is_symlink():
                problems.append(f"shared/{name} is a link")
                found.add(name)
            elif path.is_file() and path.name not in IGNORED:
                found.add(name)
                if name not in approved:
                    problems.append(f"shared/{name} is not in shared/{LIST}")
                elif hashlib.sha256(path.read_bytes()).hexdigest() != approved[name]:
                    problems.append(f"shared/{name} does not match its approved checksum")
    for name in sorted(set(approved) - found):
        problems.append(f"shared/{name} is listed but missing")
    if not approved:
        problems.append("No approved files are listed")
    return problems


def main():
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
    problems = check(root)
    for problem in problems:
        print(f"FAIL: {problem}")
    if problems:
        return 1
    print("Shared files match the approved checksums.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
