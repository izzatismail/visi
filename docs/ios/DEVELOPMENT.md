# Development: iOS

Status: **Approved (2026-12-30)**, TASK-017. Commands become usable in build task B01, which must confirm each one. All run from `ios/`. The table under Commands was run in B01 on 2026-12-31 with Xcode 27.3; the simulator install commands were not. Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**.

## Setup
- Minimum iOS version: 26.0. Xcode 27.2 or later, never Xcode 26: it cannot open the project. 27.3 with the iOS 27.3 simulator and the iPhone Duo and iPad device types is installed (Verified 2026-12-29).
- If the active developer directory is the command-line tools, point the shell at Xcode. This changes nothing system-wide:

```bash
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
```
- **iOS 26.0 simulator:** installed on the development machine (2026-12-30, TASK-018; build 23A343). On another machine it is a system-wide install, free, about 8 GB to download, run by the user. In the same shell as above:

```bash
xcodebuild -downloadPlatform iOS -buildVersion 26.0 -architectureVariant arm64
xcrun simctl create "Visi iOS 26" "iPhone 17" iOS26.0
xcrun simctl list runtimes
```

  The last command should list iOS 26.0 and 27.3. Whether these exact commands were the ones used for that install is not recorded. If the download is refused, use Xcode > Settings > Components > Add Platforms. To remove it later, use the same screen.
- Real iPhones: running the app registers its ID with Apple. Spikes use a throwaway ID; the real one waits for the name check (plan, U7).
- `Local.xcconfig` (ignored by git) holds the user's team ID. It is not needed for simulator builds without iCloud.
- There are no third-party Swift packages yet. When there are, they are pinned in `Package.resolved`, which is committed.

## Commands
| Task | Command |
|---|---|
| Format and lint check | `scripts/check-format.sh` |
| Fix formatting | `xcrun swift-format format --in-place --recursive Visi/Visi Visi/VisiTests Visi/VisiUITests VisiKit/Sources VisiKit/Tests` |
| Domain tests | `swift test --package-path VisiKit` |
| Debug build and compile tests | `xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -derivedDataPath build -destination 'generic/platform=iOS Simulator' build-for-testing` |
| Unit tests | `xcodebuild -project Visi/Visi.xcodeproj -scheme Visi -derivedDataPath build -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -only-testing:VisiTests test` |
| Unit tests on the minimum version | the same with `-destination 'platform=iOS Simulator,name=Visi iOS 26,OS=26.0'` (without `OS=26.0`, `xcodebuild` looks only at the newest iOS and finds nothing) |
| UI tests, locally | the same with `-only-testing:VisiUITests` |

## Simulators
| Simulator | Why |
|---|---|
| iPhone 18 Pro, iOS 27.3 | Default for screen checks |
| "Visi iOS 26" (iPhone 17, iOS 26.0) | The minimum version: changed screens in every iOS task |
| iPhone 17, iOS 27.2 | In CI, not on the development machine |
| iPhone Duo | LAY tests, closed, open and part-folded |
| iPad (A16) | Tablet layout |

## Project-specific checks
| Check | Script (made in) |
|---|---|
| Entitlements, usage texts, embedded bundles and App Intents of the built app match the approved list | `scripts/check-entitlements.sh` (B01) |
| Same text keys and wording as Android, both languages complete | `../scripts/check-strings.py` (B01) |
| Shared fonts, themes, artwork and animations are the approved files | `../scripts/check-shared.py`, by SHA-256 (B02) |
| Every bundled font loads, in the app and widget | unit test (B02, B11) |
| No `print` or logging of content (one debug-only call in `Data/SavedWithoutSync.swift` excepted); no networking outside `Data/Backup`; no team ID in a committed file. A pattern check on the source text, not proof that the app does no networking | `scripts/check-sources.sh` (B01) |

CI: runner `xcode-27` (standard, free for public repos; never `xcode-27-xlarge`), Xcode 27.2, `iPhone 17` with iOS 27.2. It builds for minimum iOS 26.0, so a newer API without a version check fails the build. It runs every check, the unit tests and one start-up UI test on 27.2. **iOS 26.0 is not on the runner.** B01 tries a second job that downloads it, after deleting simulators it does not need. If that does not fit (plan, B01), the iOS 26.0 tests run on the development machine only. Other UI tests, and anything that needs an iCloud account, run by hand.

## Save times and large documents (plan, P1 and P6)
**In the tests:** `LibraryLimitTests` (part of the unit tests) restores and then edits the expected document, the worst case and one of about 31 MB, also after a restart of the store. It is a debug build and records no times. Running out of memory cannot be caught on iOS: the system ends the app. A simulator sets no memory limit, so this is not shown for a real phone.

**The P6 figures** come from a Release build on a simulator. A temporary harness, never committed, is called from `AppContainer.openLibrary` instead of the load and clean-up. It is started once for each phase with `SIMCTL_CHILD_` environment variables and writes its figures to a file in the app's `Documents`, because the app logs nothing:
- in a fresh install: a restore (`exclusively { replace(...) }`) of the sample document, then 15 saves that each change one note;
- after `simctl terminate`, in a new process: the first `load()`, 15 more such saves, 11 runs of `LibraryChecks`, 15 times the encoding, `F_FULLFSYNC` write and rename of the same library, and 15 folder syncs.

Each document holds 240 months, each with a goal, 9 photos and full picks. "Expected" has 4 notes of 200 mixed characters a month, "worst" one note of 500 4-byte characters a day, "near limit" 62 of those a month. A full save is the time of one `edit`, including the request for background time.

Measured 2027-01-01 (TASK-023), on simulators only (Apple silicon host), two runs each; ms, median of 15 saves, range over the runs and over before and after the restart:

| Document | iPhone 18 Pro, iOS 27.3 | "Visi iOS 26", iOS 26.0 | P6 limit |
|---|---|---|---|
| Expected (0.7 MB), full save | 21 to 23 | 23 to 24 | 100 |
| Worst case (15.6 MB), full save | 124 to 128 | 147 to 150 | 300 |
| Near limit (31.3 MB), full save | 238 to 242 | 285 to 289 | none |
| Worst case, encode, write and rename | 33 | 47 to 49 | 100 |
| Worst case, `LibraryChecks` alone | 74 to 77 | 85 to 86 | none |
| Worst case, first load of a process | 137 to 140 | 148 to 152 | none |
| Folder sync | 3 to 4 | 3 to 4 | none |

The highest peak memory footprint was 131 MB (near limit, iOS 26.0); at the worst case 85 MB. A simulator's times and memory say little about a phone: real phones are not measured (B19). The folder sync call succeeds on both versions; that says nothing about surviving a power cut.

Measured again 2027-01-02 (TASK-024, after the store began publishing its state), the same way and on the same simulators, with a rewritten harness (the TASK-023 one was not committed); each save changes the last note of the last month. Two runs each, on an otherwise idle machine; ms, median of 15 saves, range as above. The TASK-023 figures are the table above.

| Document | iPhone 18 Pro, iOS 27.3 | "Visi iOS 26", iOS 26.0 | P6 limit |
|---|---|---|---|
| Expected (0.9 MB), full save | 23 | 24 | 100 |
| Worst case (16.0 MB), full save | 125 to 126 | 148 to 149 | 300 |
| Near limit (31.9 MB), full save | 235 to 241 | 284 to 288 | none |
| Worst case, encode, write and rename | 33 | 47 to 49 | 100 |
| Worst case, `LibraryChecks` alone | 76 | 84 to 85 | none |
| Worst case, first load of a process | 138 to 141 | 149 to 151 | none |
| Folder sync | 3 to 5 | 3 to 4 | none |

No limit was missed. The sizes differ a little from the TASK-023 ones because the sample text is not the same. The highest peak memory footprint was 136 MB (near limit, iOS 26.0); at the worst case 85 MB (TASK-023: 131 and 85). These two are from a second run of the same harness, after a fix; the times were not taken from it. The first run gave 162 and 95 MB: the extra memory was the app's, which then encoded the document twice to see that an edit had changed nothing (one save of the second phase is such an edit). It now compares the strings.

## Secrets
None in the app or repo. Signing certificates and the Apple account stay with the user. The team ID is not a secret but is kept out of this public repo.
