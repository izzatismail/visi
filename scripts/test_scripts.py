"""Tests for the repository check scripts. Run: python3 -m unittest discover -s scripts"""

import importlib.util
import json
import os
import plistlib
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

    def test_ios_without_a_catalog_fails(self):
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "ios").mkdir()
            problems, _ = check_strings.check(root)
        self.assertIn("iOS: no String Catalog found", problems)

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


class ChangedPlatformsGitTest(unittest.TestCase):
    """A throwaway repository, because git quotes unusual names unless the script asks it not to."""

    def changed_in_commit(self, path):
        with tempfile.TemporaryDirectory() as folder:
            # No user or system settings, so git's default quoting applies on every machine.
            environment = {**os.environ, "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1"}

            def git(*arguments):
                identity = ["-c", "user.name=test", "-c", "user.email=test"]
                return subprocess.run(
                    ["git", *identity, *arguments],
                    cwd=folder,
                    env=environment,
                    capture_output=True,
                    text=True,
                    check=True,
                ).stdout.strip()

            git("init", "--quiet")
            git("commit", "--quiet", "--allow-empty", "-m", "base")
            base = git("rev-parse", "HEAD")
            file = Path(folder) / path
            file.parent.mkdir(parents=True)
            file.write_text("x", encoding="utf-8")
            git("add", "--all")
            git("commit", "--quiet", "-m", "change")
            result = subprocess.run(
                ["bash", str(SCRIPTS / "changed-platforms.sh"), base, "HEAD"],
                cwd=folder,
                env=environment,
                capture_output=True,
                text=True,
                check=True,
            )
            return result.stdout.split()

    def test_names_git_would_quote_still_count(self):
        for name in ("caf\u00e9.kt", 'a"b.kt', "a\\b.kt", "a\tb.kt", "a\nb.kt"):
            with self.subTest(name=name):
                self.assertEqual(["android=true", "ios=false"], self.changed_in_commit(f"android/{name}"))
                self.assertEqual(["android=false", "ios=true"], self.changed_in_commit(f"ios/{name}"))

    def test_unknown_commit_fails(self):
        result = subprocess.run(
            ["bash", str(SCRIPTS / "changed-platforms.sh"), "no-such-commit", "HEAD"],
            cwd=SCRIPTS,
            capture_output=True,
        )
        self.assertNotEqual(0, result.returncode)


class CiGateTest(unittest.TestCase):
    def gate(self, **values):
        environment = {
            "PATH": os.environ["PATH"],
            "CHANGES_RESULT": "success",
            "ANDROID_NEEDED": "true",
            "ANDROID_RESULT": "success",
            "IOS_NEEDED": "false",
            "IOS_RESULT": "skipped",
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


class AndroidManifestCheckTest(unittest.TestCase):
    """A made-up merged manifest and approved list."""

    LAUNCHER = (
        '<intent-filter><action android:name="android.intent.action.MAIN"/>'
        '<category android:name="android.intent.category.LAUNCHER"/></intent-filter>'
    )
    APPROVED = (
        "exported activity a.Main -\n"
        "intent-filter a.Main action(name=android.intent.action.MAIN) "
        "category(name=android.intent.category.LAUNCHER)\n"
    )

    def check(self, filters="", application="", launcher=LAUNCHER, approved=APPROVED):
        manifest = (
            '<manifest xmlns:android="http://schemas.android.com/apk/res/android">'
            '<application android:allowBackup="true" android:dataExtractionRules="@xml/data_extraction_rules" '
            f'android:fullBackupContent="@xml/backup_rules" {application}>'
            f'<activity android:name="a.Main" android:exported="true">{launcher}{filters}</activity>'
            "</application></manifest>"
        )
        with tempfile.TemporaryDirectory() as folder:
            paths = [Path(folder) / "AndroidManifest.xml", Path(folder) / "allowlist.txt"]
            paths[0].write_text(manifest, encoding="utf-8")
            paths[1].write_text(approved, encoding="utf-8")
            script = SCRIPTS.parent / "android/scripts/check-manifest.sh"
            return subprocess.run(["bash", str(script), *map(str, paths)], capture_output=True).returncode

    def test_approved_manifest_passes(self):
        self.assertEqual(0, self.check())
        self.assertEqual(0, self.check(application='android:usesCleartextTraffic="false"'))

    def test_new_intent_filter_on_an_approved_component_fails(self):
        browsable = (
            '<intent-filter><action android:name="android.intent.action.VIEW"/>'
            '<category android:name="android.intent.category.DEFAULT"/>'
            '<category android:name="android.intent.category.BROWSABLE"/>'
            '<data android:scheme="visi"/></intent-filter>'
        )
        self.assertEqual(1, self.check(filters=browsable))

    def test_changed_action_category_data_or_filter_attribute_fails(self):
        for added in (
            '<action android:name="android.intent.action.SEND"/>',
            '<category android:name="android.intent.category.BROWSABLE"/>',
            '<data android:mimeType="image/*"/>',
        ):
            changed = self.LAUNCHER.replace("</intent-filter>", added + "</intent-filter>")
            self.assertEqual(1, self.check(launcher=changed), added)
        prioritised = self.LAUNCHER.replace("<intent-filter>", '<intent-filter android:priority="9">')
        self.assertEqual(1, self.check(launcher=prioritised))

    def test_approved_filter_missing_from_the_build_fails(self):
        self.assertEqual(1, self.check(launcher=""))

    def test_cleartext_and_network_security_config_fail(self):
        for setting in (
            'android:usesCleartextTraffic="true"',
            'android:usesCleartextTraffic="@bool/cleartext"',
            'android:networkSecurityConfig="@xml/network"',
        ):
            self.assertEqual(1, self.check(application=setting), setting)


class AndroidSourceCheckTest(unittest.TestCase):
    def check(self, path, text='fun f() = println("x")\n'):
        with tempfile.TemporaryDirectory() as folder:
            for name, body in (("app/src/main/A.kt", "class A\n"), (path, text)):
                source = Path(folder) / name
                source.parent.mkdir(parents=True, exist_ok=True)
                source.write_text(body, encoding="utf-8")
            script = SCRIPTS.parent / "android/scripts/check-sources.sh"
            return subprocess.run(["bash", str(script), folder], capture_output=True).returncode

    def test_every_module_and_shipped_source_set_is_checked(self):
        for path in (
            "app/src/main/kotlin/B.kt",
            "domain/src/release/kotlin/B.kt",
            "data/src/main/kotlin/B.kt",
            "feature/month/src/main/java/B.java",
            "app/src/paid/kotlin/B.kt",
        ):
            self.assertEqual(1, self.check(path), path)

    def test_debug_tests_and_build_output_are_not_checked(self):
        for path in ("app/src/debug/B.kt", "app/src/test/B.kt", "app/src/androidTest/B.kt", "app/build/src/main/B.kt"):
            self.assertEqual(0, self.check(path), path)


class IosSourceCheckTest(unittest.TestCase):
    def check(self, path, text):
        with tempfile.TemporaryDirectory() as folder:
            source = Path(folder) / path
            source.parent.mkdir(parents=True, exist_ok=True)
            source.write_text(text, encoding="utf-8")
            (Path(folder) / "Visi/Visi").mkdir(parents=True, exist_ok=True)
            script = SCRIPTS.parent / "ios/scripts/check-sources.sh"
            return subprocess.run(["bash", str(script), folder], capture_output=True).returncode

    def test_clean_source_passes(self):
        self.assertEqual(0, self.check("VisiKit/Sources/VisiDomain/A.swift", "import Foundation\n"))

    def test_logging_fails(self):
        for line in ('print("x")', "import os", 'NSLog("x")', 'let log = Logger(subsystem: "a", category: "b")'):
            self.assertEqual(1, self.check("Visi/Visi/A.swift", line), line)

    def test_networking_is_allowed_only_in_data_backup(self):
        line = "let session = URLSession.shared\n"
        self.assertEqual(1, self.check("Visi/Visi/UI/A.swift", line))
        self.assertEqual(0, self.check("Visi/Visi/Data/Backup/A.swift", line))

    def test_domain_imports_foundation_only(self):
        for line in ("import SwiftUI", "@testable import Visi", "public import UIKit"):
            self.assertEqual(1, self.check("VisiKit/Sources/VisiDomain/A.swift", line), line)

    def test_committed_team_id_setting_fails(self):
        self.assertEqual(1, self.check("Base.xcconfig", "DEVELOPMENT_TEAM = X\n"))
        self.assertEqual(0, self.check("Base.xcconfig", "// DEVELOPMENT_TEAM = X\n"))


class IosBuiltAppCheckTest(unittest.TestCase):
    """A made-up app folder stands in for a build."""

    def check(self, info=None, entitlements=None, malay=None, extension=False):
        allowlist = SCRIPTS.parent / "ios/privacy-allowlist.json"
        with tempfile.TemporaryDirectory() as folder:
            app = Path(folder) / "Visi.app"
            for language in ("en", "ms"):
                (app / f"{language}.lproj").mkdir(parents=True)
            if malay is not None:
                (app / "ms.lproj/InfoPlist.strings").write_bytes(plistlib.dumps(malay))
            if extension:
                (app / "PlugIns/Other.appex").mkdir(parents=True)
                (app / "PlugIns/Other.appex/Info.plist").write_bytes(plistlib.dumps({"CFBundleExecutable": "Other"}))
                (app / "PlugIns/Other.appex/Other").write_bytes(plistlib.dumps({"application-identifier": "x"}))
            values = {"CFBundleExecutable": "Visi", "CFBundleDevelopmentRegion": "en", "MinimumOSVersion": "26.0"}
            (app / "Info.plist").write_bytes(plistlib.dumps({**values, **(info or {})}))
            granted = {"application-identifier": "x", **(entitlements or {})}
            (app / "Visi").write_bytes(b"\x00binary\x00" + plistlib.dumps(granted) + b"\x00")
            script = SCRIPTS.parent / "ios/scripts/check-entitlements.sh"
            return subprocess.run(
                ["bash", str(script), str(app), str(allowlist)], capture_output=True, text=True
            ).returncode

    def test_plain_app_passes(self):
        self.assertEqual(0, self.check())

    def test_approved_add_to_photos_text_passes_in_both_languages(self):
        approved = json.loads((SCRIPTS.parent / "ios/privacy-allowlist.json").read_text(encoding="utf-8"))
        wording = approved["usage"]["NSPhotoLibraryAddUsageDescription"]
        info = {"NSPhotoLibraryAddUsageDescription": wording["en"]}
        self.assertEqual(0, self.check(info, malay={"NSPhotoLibraryAddUsageDescription": wording["ms"]}))
        self.assertEqual(1, self.check(info))

    def test_reading_photos_and_unlisted_usage_texts_fail(self):
        for key in ("NSPhotoLibraryUsageDescription", "NSCameraUsageDescription"):
            self.assertEqual(1, self.check({key: "text"}), key)

    def test_entitlements_urls_extensions_and_minimum_version_fail(self):
        self.assertEqual(1, self.check(entitlements={"aps-environment": "development"}))
        self.assertEqual(1, self.check({"CFBundleURLTypes": []}))
        self.assertEqual(1, self.check({"MinimumOSVersion": "27.0"}))
        self.assertEqual(1, self.check(extension=True))


if __name__ == "__main__":
    unittest.main()
