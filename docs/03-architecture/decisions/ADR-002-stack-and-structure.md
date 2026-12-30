# ADR-002: Stack, minimum versions and structure

Status: **Approved (2026-12-30)**, TASK-017. Sources: [research log](../RESEARCH-LOG.md) (R-numbers). Text added by TASK-018 is not covered by that approval; changes it proposes are marked **Proposed (TASK-018)**.

## Context
- Two separate native apps in one repo, built Android then iOS for each task (D1). The project standard fixes MVVM with clean architecture, Kotlin and Compose, Swift and SwiftUI.
- Both folders hold only empty starter projects. Android has minimum API 29 and target 37 and no activity. iOS has minimum 27.3 and "Hello, world!" (Verified, read from the repo).

## Decision

| Area | Android | iOS |
|---|---|---|
| Minimum OS | Android 10 (API 29), as in the starter | iOS 26.0 (the starter says 27.3) |
| Target / build SDK | 37 / 37.1 (compile SDK changed from 37: decided by the user, 2026-12-30, TASK-018) | 27.x SDK, Xcode 27.2 in CI, 27.3 locally |
| Language and UI | Kotlin 2.5.0, Jetpack Compose (BOM 2026.12.00), Material 3 used only as a base, restyled with Visi tokens | Swift 6 language mode, SwiftUI |
| Structure | Gradle modules `:app` and `:domain` | App target, `VisiWidget` extension, local Swift package `VisiKit` (`VisiDomain`, `VisiDesign`) |
| Dependency injection | By hand: one `AppContainer` created at start | By hand: one `AppContainer` created at start |
| Navigation | Navigation 3 | `NavigationStack` |
| Screen state | `ViewModel` with `StateFlow` | `@Observable` view models on the main actor |
| Format and lint | Spotless with ktlint, Android lint | `swift-format` from Xcode |
| Tests | JUnit 4, coroutines-test, Compose UI tests | Swift Testing, XCUITest for a few flows |
| CI | `ubuntu-24.04` | `xcode-27` standard runner |

**Android compile SDK (decided by the user, 2026-12-30).** Compose BOM 2026.12.00 does not build with compile SDK 37.0: Compose UI 1.13.1 needs 37.1 or later. The user chose to keep the BOM and compile with SDK 37.1. Target stays 37 and minimum 29.

```kotlin
compileSdk { version = release(37) { minorApiLevel = 1 } }
```

Checked by build only (spike S3, AGP 9.5.3, Gradle 9.6.0, Kotlin 2.5.0): `assembleDebug` passes and `lintDebug` has 0 errors. **Nothing was run on an emulator or device with this combination**, and the other planned libraries were not built together. Whether the CI runner has SDK 37.1 is not checked (B01).

### What the two apps share
No shared code. They share **data files and test cases**, in `shared/`:

| Folder | Holds |
|---|---|
| `fonts/` | The files in ADR-001 with their licences |
| `themes/` | `minimal.json`, `warm.json`, `dark.json` (THM-3) |
| `artwork/` | Placeholder landscape, nine motifs and the "+" badge as path data in JSON |
| `animations/` | The four approved Lottie files |
| `fixtures/` | Inputs and expected results that both test suites must pass |

The fixtures are how "the same on both" is proven: character counting, line trimming, reminder dates, video timeline, and valid and invalid backup files.

App colours, type and spacing stay as named tokens in each app's code, as the project standard says. On-screen text stays in each platform's own format; a script checks that both have the same keys and the same wording in both languages (GEN-1, GEN-3).

### Why these minimums
- **iOS 26.0:**
  - Decided by the user, so that people who have not updated to iOS 27 can install Visi. iOS 26 and iOS 27 run on the same iPhones, according to press reports (iPhone 11 and later). Apple's last figure was 79% of iPhones on iOS 26, in June 2026 (R12).
  - **Built with Xcode 27, not 26.** Xcode 27.2 and 27.3 support apps for iOS 15 and later and simulators for iOS 17 and later (R33). Apps built with Xcode 26 do not use the whole iPhone Duo screen (R2), and Xcode 26 cannot open this project's file format (R33).
  - **How it is tested:** see "Testing two iOS versions" below.
- **Android 10:** saving a video needs no storage permission from this version on (from memory, unverified; checked in build task B14), and separate rules for cloud backup and phone transfer exist from Android 9 (R3). Share of phones below Android 10: not checked.

### What needs more than iOS 26.0
Checked against the iOS 27.3 SDK (R34). A sample using the main system calls planned here compiles for iOS 26.0.

| Item | Needs | On older versions |
|---|---|---|
| `reservedRegions(kind: .division)`, the fold position | iOS 27.1 | Called only inside `if #available(iOS 27.1, *)`, in one helper. Without it there is no fold, and the layout comes from the window width alone. The iPhone Duo simulators we found all run 27.1 or later, so no foldable iPhone should be affected (Inferred) |
| Toolbars at the side on iPhone Duo | The system does it on iPhone Duo | Normal toolbars; no code of ours |
| `ArrangementView` | iOS 27.1 | Not used |
| Tinted widget images | iOS 18 | Available |
| Lottie 4.6.1, ZIPFoundation 0.9.21 | iOS 13, iOS 9 | Available |

**Nothing in the plan is impossible on iOS 26.0.** Compiling does not prove the same behaviour, so spikes S1, S3 and S5 and every iOS task are also run on 26.0.

### Testing two iOS versions
| Where | iOS 27 | iOS 26.0 |
|---|---|---|
| Development machine | 27.3, installed; full screen checks | Must be installed by the user, about 8 GB. The changed screens are used on it in every iOS task |
| CI, `xcode-27` runner, free | 27.2, already there; unit tests and one start-up test | Not on the runner. The compiler check for newer APIs runs anyway. A second job that downloads the simulator is tried in B01; if it does not fit, the tests run locally only |

GitHub's `macos-26` runner is also free and has simulators for iOS 26.2, 26.4 and 26.5, but only Xcode 26, which cannot open the project (R33). Running tests there that were built by Xcode 27 might work; it has not been tried.

### Why no injection library
The app has about 15 screens and one data store. Constructor injection from one container needs no library or code generation, and is the same on both platforms.

### Why the `:domain` module and `VisiDomain` package
They cannot import Android, SwiftUI or storage types, so the layer rule is enforced by the compiler. Their tests run without an emulator or simulator.

## Alternatives

| Option | Why not |
|---|---|
| iOS 27.2 minimum | One simulator version and no version check for the fold, but everyone on iOS 26 would have to update first. Recommended at first; the user chose 26.0 |
| iOS 26.2 or 26.5 minimum | On GitHub's `macos-26` runner, but that runner cannot build the project, so nothing is gained |
| Kotlin Multiplatform or Rust core | One implementation of the rules, but it adds a toolchain and a bridge, and the project standard is native per platform. The shared rules are small |
| Hilt 2.61 (Android) | Good for large apps; code generation and a Gradle plugin for little gain here |
| One module per feature | Slower to set up, no benefit at this size |
| Navigation Compose, or hand-written navigation | Works; Navigation 3 is the current Compose-first library and gives back handling and saved state |
| Generated strings from one shared file | Another build step; a check script gives the same guarantee |

## Consequences
- Rules are written twice. The shared fixtures must grow with every rule.
- People on iOS 18 or older must update before installing.
- Every iOS task is checked on two iOS versions. Any later use of an API newer than 26.0 needs a version check and a stated fallback.
- Libraries and versions: see the [plan](../../04-development/IMPLEMENTATION-PLAN.md), section 3.
