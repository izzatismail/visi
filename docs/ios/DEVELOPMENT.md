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
| No `print` or logging of content; no networking outside `Data/Backup`; no team ID in a committed file. A pattern check on the source text, not proof that the app does no networking | `scripts/check-sources.sh` (B01) |

CI: runner `xcode-27` (standard, free for public repos; never `xcode-27-xlarge`), Xcode 27.2, `iPhone 17` with iOS 27.2. It builds for minimum iOS 26.0, so a newer API without a version check fails the build. It runs every check, the unit tests and one start-up UI test on 27.2. **iOS 26.0 is not on the runner.** B01 tries a second job that downloads it, after deleting simulators it does not need. If that does not fit (plan, B01), the iOS 26.0 tests run on the development machine only. Other UI tests, and anything that needs an iCloud account, run by hand.

## Secrets
None in the app or repo. Signing certificates and the Apple account stay with the user. The team ID is not a secret but is kept out of this public repo.
