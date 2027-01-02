# Development: Android

Status: **Approved (2026-12-30)**, TASK-017. The commands below were confirmed in build task B01 (run on the development machine, 2026-12-31). All run from `android/`. Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**.

## Setup
- JDK 21, Android SDK platform **37.1** (compile SDK, decided by the user 2026-12-30, ADR-002) and build-tools 36.0.0. Platform 37.1 was installed on 2026-12-30. CI: the workflow installs 37.1 if the runner does not have it; CI has not run yet.
- Set `JAVA_HOME` and `ANDROID_HOME`. Never commit `local.properties`.
- Emulators. Installed by 2026-12-30: API 29, 30 and 37 phones and two foldable shapes (4:3 and 1:1). Others are installed by the user in Android Studio's Device Manager (free):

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

The checksum is Gradle's official one for 9.6.0 (Verified). The jar in the repo passes it (B01 replaced the starter's 9.0/9.1 jar).

**Warning:** emulator tests uninstall the app and delete its data.

## Project-specific checks
| Check | Script (made in) |
|---|---|
| Permissions, reachable (exported) components and their intent filters in the merged manifest match the approved list; no cleartext traffic, no network security config | `scripts/check-manifest.sh` (B01) |
| Backup rules: cloud excludes all, transfer includes the library | unit test on the XML, which also fails on a copy outside `src/main/res/xml/` (B01); `scripts/check-transfer.sh emulator-NNNN` (B03; uninstalls the app; see the limit below) |
| Same text keys and wording as iOS, both languages complete | `../scripts/check-strings.py` (B01) |
| Shared fonts, themes, artwork and animations are the approved files | `../scripts/check-shared.py`, by SHA-256 (B02) |
| No log calls outside the debug source set; no networking outside `data/backup` | `scripts/check-sources.sh` (B01) |

**Transfer script limit** (spike S5): on API 37, one emulator cannot restore into a build with the same rules; nothing comes back. **Approved (2026-12-30), TASK-018**: on API 31 and later the script checks what is sent, by restoring into a build of the same app ID without rules (P10). The script refuses anything but an emulator and uses sample data only; the no-rules build is for tests only and can never be released. The rules are also checked in the release merged manifest. A real two-phone transfer is a separate check before release.

**Emulator limits seen in the spikes:** the API 29 image (google_apis arm64) could not encode video and locks night mode, so neither is verified on Android 10.

CI runs all of these except the emulator tests, which run locally.

## Save times and large documents (plan, P1 and P6)
**In the tests:** `LibraryLimitOnDeviceTest` (part of the emulator tests) restores and then edits the expected document, the worst case and one of about 31 MB, and logs save times: `adb logcat -d -s VisiP6`. It checks that each is saved, and that near the limit a failure leaves the stored document as it was. It is a debug build, so its times are not the P6 figures.

**The P6 figures** come from a release (R8) build signed with the debug key. A temporary harness, never committed, is called from `AppContainer.openLibrary` instead of the load and clean-up, and logs:
- in a fresh install: a restore (`exclusively { replace(...) }`) of the sample document, then 15 saves that each change one note;
- after `am force-stop`, in the new process: the first `load()`, 15 more such saves, and 11 runs of `LibraryChecks`.

Each document holds 240 months, each with a goal, 9 photos and full picks. "Expected" has 4 notes of 200 mixed characters a month, "worst" one note of 500 4-byte characters a day, "near limit" 62 of those a month. A full save is the time of one `edit`.

Measured 2027-01-01 (TASK-023), on emulators only, two runs each; ms, median of 15 saves, range over the runs and over before and after the restart:

| Document | API 29 (4 cores) | API 37 (1 core) | P6 limit |
|---|---|---|---|
| Expected (0.7 MB), full save | 18 to 25 | 17 to 30 | 100 |
| Worst case (15.6 MB), full save | 87 to 89 | 98 to 109 | 300 |
| Near limit (31.3 MB), full save | 169 to 177 | 205 to 494 | none |
| Worst case, first load of a process | 390 to 395 | 1271 to 1382 | none |

The first save of a process took up to 360 ms at the worst case on API 37. Encoding and writing alone (P6, limit 100 ms median) was measured by a second harness that times `LibrarySerializer.writeTo`, the file flush and the rename 15 times at the worst case: median 42 ms on API 29 and 49 to 52 ms on API 37 (1 core). Real phones are not measured (B19).

Measured again 2027-01-02 (TASK-024, after the store began publishing its state), the same way and on the same emulators, with a rewritten harness; each save changes the last note of the last month. Two runs each, and two more of the worst case on API 37; ms, median of 15 saves, range as above:

| Document | API 29 (4 cores) | API 37 (1 core) | P6 limit |
|---|---|---|---|
| Expected (0.7 MB), full save | 16 to 19 | 11 to 21 | 100 |
| Worst case (15.6 MB), full save | 84 to 86 | 98 to 274 | 300 |
| Near limit (31.3 MB), full save | 165 to 170 | 191 to 197 | none |
| Worst case, first load of a process | 319 to 370 | 771 to 1146 | none |
| Worst case, encode and write | 39 to 40 | 47 to 48 | 100 |

On API 37, seven of the eight worst-case medians were 98 to 101 ms. The 274 ms one was in a process where the checks alone, which this task did not change, also took three times as long as in the others (137 ms against 41 to 44), so it was probably the machine (inferred).

## Secrets
None in the app or repo. Later, on the user's machine only: the upload keystore and `keystore.properties` (ignored by git). OAuth client IDs for Android are matched by package name and certificate, so no value goes into the code.
