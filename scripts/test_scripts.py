"""Tests for the repository check scripts. Run: python3 -m unittest discover -s scripts"""

import importlib.util
import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent

spec = importlib.util.spec_from_file_location("check_strings", SCRIPTS / "check-strings.py")
check_strings = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_strings)


class CheckStringsTest(unittest.TestCase):
    def run_check(self, english, malay, ios=None):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            for name, body in (("values", english), ("values-ms", malay)):
                path = root / "android/app/src/main/res" / name
                path.mkdir(parents=True)
                (path / "strings.xml").write_text(f"<resources>{body}</resources>", encoding="utf-8")
            if ios is not None:
                (root / "ios").mkdir()
                strings = {
                    key: {
                        "localizations": {
                            language: {"stringUnit": {"state": "translated", "value": value}}
                            for language, value in values.items()
                        }
                    }
                    for key, values in ios.items()
                }
                catalog = {"sourceLanguage": "en", "strings": strings}
                (root / "ios/Localizable.xcstrings").write_text(json.dumps(catalog), encoding="utf-8")
            return check_strings.check(root)

    def test_complete_android_passes_and_says_ios_is_not_compared(self):
        problems, notes = self.run_check('<string name="a">One</string>', '<string name="a">Satu</string>')
        self.assertEqual([], problems)
        self.assertIn("NOT compared", notes[0])

    def test_missing_malay_fails(self):
        problems, _ = self.run_check('<string name="a">One</string>', "")
        self.assertEqual(["Android ms: a is missing"], problems)

    def test_untranslatable_needs_no_malay(self):
        problems, _ = self.run_check(
            '<string name="n" translatable="false">Visi</string><string name="a">One</string>',
            '<string name="a">Satu</string>',
        )
        self.assertEqual([], problems)

    def test_placeholders_must_match(self):
        problems, _ = self.run_check('<string name="a">%1$s left</string>', '<string name="a">tinggal</string>')
        self.assertEqual(["Android: a has different placeholders in English and Malay"], problems)

    def test_same_wording_with_platform_escapes_and_placeholders_passes(self):
        problems, _ = self.run_check(
            '<string name="a">%1$s\\\'s goal: %2$d</string>',
            '<string name="a">Matlamat %1$s: %2$d</string>',
            {"a": {"en": "%1$@'s goal: %2$lld", "ms": "Matlamat %1$@: %2$lld"}},
        )
        self.assertEqual([], problems)

    def test_different_wording_fails(self):
        problems, _ = self.run_check(
            '<string name="a">One</string>',
            '<string name="a">Satu</string>',
            {"a": {"en": "One!", "ms": "Satu"}},
        )
        self.assertEqual(["en: a is worded differently on Android and iOS"], problems)

    def test_key_on_one_platform_only_fails(self):
        problems, _ = self.run_check(
            '<string name="a">One</string>',
            '<string name="a">Satu</string>',
            {"b": {"en": "One", "ms": "Satu"}},
        )
        self.assertIn("en: a is missing on iOS", problems)
        self.assertIn("en: b is missing on Android", problems)

    def test_plurals_are_refused_not_skipped(self):
        problems, _ = self.run_check('<plurals name="p"></plurals><string name="a">x</string>', "")
        self.assertTrue(any("not supported" in problem for problem in problems))


class ChangedPlatformsTest(unittest.TestCase):
    def changed(self, *files):
        result = subprocess.run(
            ["bash", str(SCRIPTS / "changed-platforms.sh")],
            input="\n".join(files),
            capture_output=True,
            text=True,
            check=True,
        )
        return result.stdout.split()

    def test_each_platform_folder(self):
        self.assertEqual(["android=true", "ios=false"], self.changed("android/app/build.gradle.kts"))
        self.assertEqual(["android=false", "ios=true"], self.changed("ios/Visi/App.swift"))

    def test_common_folders_need_both(self):
        for path in ("shared/a.json", "scripts/a.sh", ".github/workflows/ci.yml"):
            self.assertEqual(["android=true", "ios=true"], self.changed(path), path)

    def test_documents_need_neither(self):
        self.assertEqual(["android=false", "ios=false"], self.changed("docs/android/DEVELOPMENT.md", "README.md"))


class CiGateTest(unittest.TestCase):
    def gate(self, **values):
        environment = {
            "PATH": os.environ["PATH"],
            "CHANGES_RESULT": "success",
            "ANDROID_NEEDED": "true",
            "ANDROID_RESULT": "success",
            "IOS_NEEDED": "false",
            "IOS_RESULT": "not-built",
            **values,
        }
        return subprocess.run(["bash", str(SCRIPTS / "ci-gate.sh")], env=environment, capture_output=True).returncode

    def test_passes_when_needed_jobs_passed(self):
        self.assertEqual(0, self.gate())
        self.assertEqual(0, self.gate(ANDROID_NEEDED="false", ANDROID_RESULT="skipped"))

    def test_fails_when_a_needed_job_did_not_pass(self):
        for result in ("skipped", "failure", "cancelled", ""):
            self.assertEqual(1, self.gate(ANDROID_RESULT=result), result)

    def test_fails_when_a_needed_platform_has_no_job(self):
        self.assertEqual(1, self.gate(IOS_NEEDED="true"))

    def test_fails_when_changes_are_unknown(self):
        self.assertEqual(1, self.gate(CHANGES_RESULT="failure"))
        self.assertEqual(1, self.gate(ANDROID_NEEDED="", ANDROID_RESULT="skipped"))


if __name__ == "__main__":
    unittest.main()
