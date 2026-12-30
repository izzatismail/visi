# Development: Android

Status: **Approved (2026-12-30)**, TASK-017. Commands become usable in build task B01, which must confirm each one. All run from `android/`.

## Setup
- JDK 21, Android SDK platform 37.0 and build-tools 36.0.0 (present on the development machine, Verified 2026-12-29).
- Set `JAVA_HOME` and `ANDROID_HOME`. Never commit `local.properties`.
- Emulators. Only API 37 is installed today. The user installs the rest in Android Studio's Device Manager (free; the user does this), when the plan needs them:

| Emulator | Why | Needed from |
|---|---|---|
| API 37 phone, with Google Play | Default | now |
| API 29 or 30 phone | Oldest supported; old backup rules | B00 |
| API 31 or later phone, with Google Play | Transfer test, widget sizes | B00 |
| Foldable, resized to the Fold8 and Fold8 Ultra shapes | LAY tests | B12 |

## Commands
| Task | Command |
|---|---|
| Wrapper check, always first | `echo "497c8c2a7e5031f6aa847f88104aa80a93532ec32ee17bdb8d1d2f67a194a9c7  gradle/wrapper/gradle-wrapper.jar" \| shasum -a 256 -c -` |
| Format check / fix | `./gradlew --no-daemon spotlessCheck` / `spotlessApply` |
| Lint | `./gradlew --no-daemon :app:lintDebug` |
| Unit tests | `./gradlew --no-daemon :domain:test :app:testDebugUnitTest` |
| Debug build and UI-test compile | `./gradlew --no-daemon :app:assembleDebug :app:compileDebugAndroidTestKotlin` |
| Emulator tests | `./gradlew --no-daemon :app:connectedDebugAndroidTest` |
| Release build, unsigned | `./gradlew --no-daemon :app:assembleRelease` |

The checksum is Gradle's official one for 9.6.0 (Verified). **The jar in the repo fails it today**: it is the official 9.0/9.1 jar. B01 replaces it.

**Warning:** emulator tests uninstall the app and delete its data.

## Project-specific checks
| Check | Script (made in) |
|---|---|
| Permissions and reachable (exported) components in the merged manifest match the approved list | `scripts/check-manifest.sh` (B01) |
| Backup rules: cloud excludes all, transfer includes the library | unit test on the XML (B01); transfer test script (B03) |
| Same text keys and wording as iOS, both languages complete | `../scripts/check-strings.py` (B01) |
| Shared fonts, themes, artwork and animations are the approved files | `../scripts/check-shared.py`, by SHA-256 (B02) |
| No log calls outside the debug source set; no networking outside `data/backup` | `scripts/check-sources.sh` (B01) |

CI runs all of these except the emulator tests, which run locally.

## Secrets
None in the app or repo. Later, on the user's machine only: the upload keystore and `keystore.properties` (ignored by git). OAuth client IDs for Android are matched by package name and certificate, so no value goes into the code.
