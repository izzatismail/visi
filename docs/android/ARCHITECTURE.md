# Architecture: Android

Status: **Approved (2026-12-30)**, TASK-017. Reasons are in the [ADRs](../03-architecture/decisions/). Requirements: [PRD](../01-product/PRD.md). Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**. Section "Save this month": **Approved (2026-12-30), TASK-019**.

## Today (Verified from the repo, 2027-01-02, after B03 step 3)
Two modules, `:app` and `:domain`, with AGP 9.5.3, Gradle 9.6.0 (official 9.6.0 wrapper jar), minimum API 29, compile SDK 37.1 and target 37. One activity with Compose and Navigation 3 opens an empty Month screen, with English and Malay strings. `ui/design` holds the tokens, text styles, shared components and artwork drawing; the app packages `shared/fonts` and `shared/artwork` as assets. A debug-only gallery activity shows the components. `allowBackup="true"` with the backup rules of ADR-006 section 1. `appcompat` and `material` are removed. `:domain` holds the models of `library.json`, the text rules (ADR-004), the document checks and the `Clock` interface. `data/library` runs the strict check, reads and writes the JSON and keeps it through DataStore: one writer, one lock for backup, export, import, restore and photo clean-up, and the folder synced after a save. A save does not decode stored bytes it already knows by their SHA-256. The app creates the document and runs the clean-up when it first opens. The use cases for goal, result, notes, layout and picks are built and wired in `AppContainer` (see "Use cases"), but no screen calls them yet, and the Month screen still shows the month it was opened in. Setup done is always false until setup is built. The fixtures in `shared/fixtures/text` and `shared/fixtures/library` run as unit tests and on a phone, from `src/testShared`. The debug and release builds compile on the development machine. The CI workflow ran and passed on the B01 pull request. The rest of this page is the design, mostly not built yet.

## Stack
Kotlin 2.5.0, Compose BOM 2026.12.00, Navigation 3, DataStore, Media3 Transformer, WorkManager, Google Identity authorization, Lottie. Versions, licences and sizes: [plan](../04-development/IMPLEMENTATION-PLAN.md), section 3. `appcompat` and `material` from the starter are removed.

## Layers
```
ui (Compose, ViewModels) -> domain <- data (storage, photos, cloud, video, alarms)
```

| Module | Package | Holds |
|---|---|---|
| `:domain` (plain Kotlin, no Android) | `model` | `Library`, `MonthEntry`, `Goal`, `Note`, `Photo`, `Crop`, `RecapOptions`, `RecapTimeline` |
| | `rules` | Text counting and trimming, library checks, layout choice |
| | `usecase` | One class per action, for example `SaveGoalUseCase`, `ObserveMonthUseCase`, `PlanRemindersUseCase`, `BuildRecapTimelineUseCase` |
| | `repository` | Interfaces: `LibraryRepository`, `PhotoRepository`, `BackupRepository`, `ExportFileRepository`, `ReminderScheduler`, `WidgetUpdater`, `VideoExporter`, `Clock` |
| `:app` | `ui/<screen>` | Screen and ViewModel per screen S02 to S22 |
| | `ui/design` | Tokens, text styles, shared components |
| | `data/library`, `data/photo`, `data/backup`, `data/exportfile` | Repository implementations |
| | `video` | Theme loader, renderer, Media3 exporter |
| | `reminder`, `widget` | Alarm and boot receivers, notifications, widget provider |
| | `AppContainer.kt`, `VisiApplication.kt`, `MainActivity.kt` | Wiring, one activity |

`:domain` cannot see `:app`, so the direction is enforced by the build. ViewModels call use cases only.

## Use cases
Status: describes what is built; **not submitted for approval**. Only the two points labelled "Approved (2027-01-02), TASK-024" in the [PRD](../01-product/PRD.md) and [DATA-FORMAT](../03-architecture/DATA-FORMAT.md) are approved.

Built in B03 step 3 (TASK-024). One class each, in `domain/usecase`.

| Use case | Does |
|---|---|
| `ObserveMonthUseCase` | A `Flow<MonthState>`: `Loading`, `CouldNotLoad`, or `Loaded` with the month's entry (empty when nothing is stored, notes newest first: date, then time written), `hasStarted` and `firstYear` |
| `LoadLibraryUseCase` | Reads the document again (Retry) |
| `ObserveTodayUseCase` | The phone's date as a `StateFlow`. `follow()` runs while an activity is on screen: it reads the clock at once, then after midnight, and at least every minute |
| `SaveGoalUseCase`, `DeleteGoalUseCase`, `SetResultUseCase` | Goal with category; delete (notes and photos stay); set or clear the result |
| `AddNoteUseCase`, `EditNoteUseCase`, `DeleteNoteUseCase`, `DefaultNoteDateUseCase` | Notes |
| `SetLayoutUseCase`, `SetPicksUseCase` | Layout; the photos each layout shows |
| `LowerFirstYearUseCase` | Lowers a `firstYear` that lies after the phone's year, when the app opens or returns, unless that year is before 2000 ([DATA-FORMAT](../03-architecture/DATA-FORMAT.md)) |
| `GetCurrentMonthUseCase` | The phone's month |

- **Observing:** `LibraryRepository.state` is what was last read from the file or committed, set under the writer lock. It is never `DataStore.data` and never holds a change that was not saved. A refused or failed edit commits nothing, but an edit that finds no file reads first, and what that read finds (for example `Missing`) is published.
- **Writing:** every change is an `edit` through the single writer and applies to the latest stored month. A change returns `Saved`, `Refused` with a fixed reason, or `Failed`; none holds user content. A month left with no goal, photo or note is taken out.
- **Month not started** (MON-6): the result and note use cases refuse, by `Clock`.
- **Layout of an empty month:** it is not stored. `EmptyMonthLayouts` keeps it in memory, for a month that never had content or lost it, until the process ends; the first goal or note stores it. Photo import (B04) must take it the same way, and restore and Delete all (B10, B18) have to clear it.
- `:domain` depends on `kotlinx-coroutines-core` for `Flow`, the version the app already ships.

## Files on the phone
| Place | Content | Phone transfer |
|---|---|---|
| `files/library/library.json`, `files/library/photos/` | The user's data | yes |
| `files/state/state.json` | Setup done, suggestion shown, backup on or off, last backup | yes |
| `files/thumbs/` | Thumbnails | no, rebuilt |
| `files/widget/` | Widget snapshot | no, rebuilt |
| `noBackupFilesDir/install.json` | Install ID | never |
| `noBackupFilesDir/staging/` | Files being restored; emptied at start and after each restore | never |
| `cacheDir/work/` | Camera photo before import, export and video files on their way out; emptied at start | never |

None of it goes to Android's cloud backup (BAK-3, ADR-006).

## Permissions
| Permission | For | Asked |
|---|---|---|
| `INTERNET`, `ACCESS_NETWORK_STATE` | Drive backup only | no question |
| `POST_NOTIFICATIONS` | Reminders | S04 or S19, Android 13 and later |
| `RECEIVE_BOOT_COMPLETED` | Reminders after restart | no question |

Not requested: camera, photos, storage, location, exact alarms. The photo picker and the phone's own camera app need none. So the "camera refused" state cannot happen on Android; "no camera app" shows the same message. WorkManager adds `WAKE_LOCK` and `FOREGROUND_SERVICE` by itself (from memory, unverified). A check compares the built app's permissions **and its reachable components** with a list in the repo.

## Save this month
**Approved (2026-12-30), TASK-019** ([ADR-008](../03-architecture/decisions/ADR-008-month-picture.md)).
- **Where:** `:domain` gets `MonthPictureOptions`, `BuildMonthPictureLayoutUseCase`, and the interfaces `TextMeasurer`, `MonthPictureMaker` and `PhotoLibrarySaver`. `:app` gets `ui/monthpicture` (screens S23 to S26), and uses the drawing parts in `video`, with nothing from Media3.
- **Files:** only Share writes one, in `cacheDir/work/picture/<random>/`. "Emptied at start" in the table above means once per process, when its first activity opens, not in `Application.onCreate`; saving, sharing, the camera and exports wait for it. It removes only what an earlier process left. Background work never uses `work/`.
- **Permissions:** none added. Saving goes through MediaStore into `Pictures/Visi`.
- **Components:** one `FileProvider`, not exported, with one named root per use: `camera`, `picture`, `video`, `export`. Other apps get read access to one address; only the camera gets write access, to its own file.
- **Metadata:** the encoded JPEG goes through the same allowlist step and check as on iOS (ADR-003, P5).

## Platform notes
- **Compile SDK 37.1** (decided by the user, 2026-12-30), target 37: needed by Compose BOM 2026.12.00 (ADR-002). Build checked only.
- **Widget font:** the system font (spike S2 failed, ADR-007).
- **Saving** (**Approved (2026-12-30), TASK-018**): one app-owned serial writer, off the main thread; the serializer streams through a 64 KiB buffer and stops at 32 MB; photos, then the document, are flushed, renamed and their folders synced (folder sync not tried) (ADR-003, P1 to P3).
- **Backup runs use a plain `Application`** up to Android 15, so nothing may cast to `VisiApplication` there.
- **Language:** `values/` is English and `values-ms/` is Malay; anything else falls back to English (GEN-2). Month names are our own strings, so both apps match.
- **Dark mode** follows `isSystemInDarkTheme()`; widget colours use `values-night`.
- **Text size:** all app text is in `sp`; layouts are tested at the largest setting.
- **State:** ViewModel plus saved state keeps month, draft and scroll through folding and process death.
- **Release build:** R8 is on; the serialization and Media3 rules are checked by running the release build.
