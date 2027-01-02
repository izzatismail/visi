# Architecture: iOS

Status: **Approved (2026-12-30)**, TASK-017. Reasons are in the [ADRs](../03-architecture/decisions/). Requirements: [PRD](../01-product/PRD.md). Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**. Section "Save this month": **Approved (2026-12-30), TASK-019**.

## Minimum version
iOS 26.0 (decided by the user, 2026-12-30; ADR-002). Built with Xcode 27. The only planned call that needs a newer version is the fold position (iOS 27.1).

## Today (Verified from the repo, 2027-01-02, after B03 step 3)
A SwiftUI app with an empty Month screen (year and month name) in a `NavigationStack`, `AppContainer` wiring, and the local package `VisiKit` with two libraries: `VisiDomain` (the data model, text rules, library checks, the repository protocol, clock and current month) and `VisiDesign` (tokens, text styles, shared components and artwork drawing). `VisiDesign` carries `shared/fonts` and `shared/artwork` through links in its `Resources` folder; the build copies the files. Its fonts are registered in code on first use, without `UIAppFonts`. A debug-only gallery, started by the launch argument `-designGallery`, shows the components. Minimum iOS 26.0, Swift 6 mode, main-actor isolation by default in the app and test targets, English and Malay string catalog, iPhone and iPad, all orientations except upside down on iPhone. Unit tests (`VisiTests`, `VisiKit`) and UI tests (`VisiUITests`). `Data/Library` runs the strict check and stores `library.json` (below); the app opens it when its first scene is shown. The use cases for goal, result, notes, layout and picks are built and wired in `AppContainer` (see "Use cases"), but no screen calls them yet, and the Month screen still shows the month it was opened in. Both apps run the fixtures in `shared/fixtures`; here they are in `VisiTests`, so that they run on a simulator. No widget, extensions, entitlements, third-party packages, privacy manifest or committed team ID. Built and tested here on simulators only.

## The library store (B03 step 2)
| File in `Data/Library` | Holds |
|---|---|
| `StrictJson` | The strict check of DATA-FORMAT.md, one pass over the bytes. It also notes unknown keys and fractions in whole numbers, from the `JsonShape` beside the document types, because `Codable` lets both through. It also notes where a zero crop number has an exponent: `JSONDecoder` refuses `0e5`, so the exponent is blanked before decoding |
| `LibraryJson`, `LibraryDocument`, `LibraryTimestamp` | Reading and writing with `Codable`, and the exact form |
| `LibraryStore` | The actor that is the one writer, on a dispatch queue of its own. Reading, changing and replacing the document has no suspension in it |
| `LibraryGate` | The one lock: edits and clean-up one at a time, sessions (backup, export, import), and restore or Delete all alone |
| `LibraryDisk` | The system calls, behind a protocol so tests can make each fail. Write, `F_FULLFSYNC`, rename, then `F_FULLFSYNC` on the folder |

- Every read goes to the file. A save reads all its bytes and skips decoding only when their SHA-256 is that of a document the store has already read in full or written.
- A change that changes nothing writes nothing and returns `saved`, as on Android. Text is compared as it would be written, so a change between composed and decomposed forms is a change.
- Only a file seen to be missing (`ENOENT`) becomes an empty library, and only before setup and without photos. A photos folder that cannot be listed is a read failure.
- Restore and Delete all never read the old document. Unlike Android, this also replaces a file that cannot be opened.
- Entering the store again from inside a session throws `LibraryReentered` (a task-local mark, which detached tasks do not carry). A backup's session ends only when its work has ended, also when cancelled. A write through the session of an import, restore or Delete all that has ended is refused. A restore or Delete all cancelled while it waits does not run; it throws once the wait is over.
- Each edit and each write of a session asks UIKit for background time (`BackgroundTime`).
- A folder sync that fails after the rename leaves the edit saved; debug builds log `E-SYNC-1` (`Data/SavedWithoutSync.swift`), and clean-up deletes nothing until a sync succeeds.
- **Running out of memory** cannot be caught on iOS: the system ends the app. The write order keeps the old document, but no "save failed" is shown. Android shows it.
- For later tasks: `setupDone` is fixed at false until B09; a photo import writes `.tmp` then `.jpg` names inside `importing` and changes the document with its session.

## Use cases
Status: describes what is built; **not submitted for approval**. Only the two points labelled "Approved (2027-01-02), TASK-024" in the [PRD](../01-product/PRD.md) and [DATA-FORMAT](../03-architecture/DATA-FORMAT.md) are approved.

Built in B03 step 3 (TASK-024), with the same names and behaviour as Android. One type each, in `VisiDomain/UseCase`.

| Use case | Does |
|---|---|
| `ObserveMonthUseCase` | An `AsyncStream<MonthState>`: `loading`, `couldNotLoad`, or `loaded` with the month's entry (empty when nothing is stored, notes newest first: date, then time written), `hasStarted` and `firstYear` |
| `LoadLibraryUseCase` | Reads the document again (Retry) |
| `ObserveTodayUseCase` | The phone's date as a `LiveValue`. `follow()` runs while a scene is on screen: it reads the clock at once, then after midnight, and at least every minute |
| `SaveGoalUseCase`, `DeleteGoalUseCase`, `SetResultUseCase` | Goal with category; delete (notes and photos stay); set or clear the result |
| `AddNoteUseCase`, `EditNoteUseCase`, `DeleteNoteUseCase`, `DefaultNoteDateUseCase` | Notes |
| `SetLayoutUseCase`, `SetPicksUseCase` | Layout; the photos each layout shows |
| `LowerFirstYearUseCase` | Lowers a `firstYear` that lies after the phone's year, when the app opens or returns, unless that year is before 2000 ([DATA-FORMAT](../03-architecture/DATA-FORMAT.md)) |
| `GetCurrentMonthUseCase` | The phone's month |

- **Observing:** `LiveValue` (in `Repository`) stands in for Android's `StateFlow`, because `VisiDomain` imports Foundation only: a value that can be read now and followed. `LibraryRepository.state` is what was last read from the file or committed, set by the store's actor. It never holds a change that was not saved. A refused or failed edit commits nothing, but an edit that finds no file, or cannot see whether there is one, reads first, and what that read finds (for example `missing`) is published. A `LiveValue` tells its watchers with no lock held, and each reads the latest value.
- **Writing:** every change is an `edit` through the single writer and applies to the latest stored month. A change returns `saved`, `refused` with a fixed reason, or `failed`; none holds user content. A month left with no goal, photo or note is taken out.
- **Month not started** (MON-6): the result and note use cases refuse, by `Clock`.
- **Layout of an empty month:** it is not stored. `EmptyMonthLayouts` keeps it in memory, for a month that never had content or lost it, until the process ends; the first goal or note stores it. Photo import (B04) must take it the same way, and restore and Delete all (B10, B18) have to clear it.
- **On screen:** `RootView` runs `AppContainer.whileVisible()` while its scene is not in the background, and again on each return. It follows the date and, after the opening load, lowers the first year.
- **Time zone:** Foundation keeps the zone it read first, so `DeviceClock` resets it before each read.

## Stack
Swift 6 mode, SwiftUI, WidgetKit, AVFoundation, Core Graphics and Core Text, PhotosUI, CloudKit, UserNotifications, BackgroundTasks. Third party: Lottie and ZIPFoundation only. Versions, licences and sizes: [plan](../04-development/IMPLEMENTATION-PLAN.md), section 3.

## Layers
```
ui (SwiftUI, view models) -> VisiDomain <- data (storage, photos, cloud, video, notifications)
```

| Target | Folder | Holds |
|---|---|---|
| `VisiKit/VisiDomain` (Foundation only) | `Model`, `Rules`, `UseCase`, `Repository` | The same names as Android's `:domain` |
| `VisiKit/VisiDesign` | | Tokens, text styles, fonts, artwork drawing; used by the app and widget |
| `Visi` (app) | `UI/<Screen>` | View and view model per screen S02 to S22 |
| | `Data/Library`, `Data/Photo`, `Data/Backup`, `Data/ExportFile` | Repository implementations, as actors |
| | `Video` | Theme loader, renderer, `AVAssetWriter` exporter |
| | `Reminder`, `WidgetBridge` | Notifications, widget snapshot |
| | `AppContainer.swift`, `VisiApp.swift` | Wiring |
| `VisiWidget` | | Small and medium widget |
| `VisiTests`, `VisiUITests` | | Tests |

`VisiDomain` cannot import the app, so the direction is enforced by the build. View models call use cases only.

## Files on the phone
| Place | Content | In the iPhone's iCloud device backup |
|---|---|---|
| `Application Support/library/` | `library.json`, `photos/` | yes (BAK-15) |
| `Application Support/state/state.json` | Setup done, suggestion shown, backup on or off, last backup | yes |
| Keychain, "this device only" | Install ID | does not move to another phone (R26) |
| `Application Support/staging/` | Files being restored; emptied at start and after each restore | excluded; the mark is set each time the folder is made, before anything is written |
| `Library/Caches/thumbs/` | Thumbnails | never, rebuilt |
| App Group `widget/` | Widget snapshot (nothing hidden is in it) | marked as excluded after each write; rebuilt |
| `tmp/work/` | Camera photo before import, export and video files on their way out; emptied at start | never |

Files keep the default protection: unreadable after a restart until the phone is first unlocked.

## Permissions and capabilities
| Item | For | Asked |
|---|---|---|
| Notifications | Reminders | S04 or S19 |
| Camera | "Take a photo" | on first use; refusal shows the drawn state |
| Add to Photos only | "Save to phone" | on first save; refusal leaves Share |
| App Group | Widget snapshot | works without the paid program (R10), but registers the ID with Apple |
| iCloud with CloudKit | Cloud backup | **needs the paid Apple Developer Program** (R10) |
| Background task | Finishing a backup | no question |

The photo picker runs outside the app and needs no library permission.

## Save this month
**Approved (2026-12-30), TASK-019** ([ADR-008](../03-architecture/decisions/ADR-008-month-picture.md)).
- **Where:** `VisiDomain` gets the same names as Android. The app gets `UI/MonthPicture` (screens S23 to S26), and uses the drawing parts in `Video`, with nothing from AVFoundation.
- **Files:** only Share writes one, in `tmp/work/picture/<random>/`; deleted once the share sheet is dismissed, and at the next start. "Emptied at start" in the table above means once per process, when its first scene is shown, not on a background launch; saving, sharing, the camera and exports wait for it. Background work never uses `work/`.
- **Permission:** the same "Add to Photos only" as videos, asked on the first "Save to phone". Its text covers pictures and videos, in both languages. The key for reading the library is never added.
- **Metadata:** the encoded JPEG goes through the allowlist step used for stored photos (ADR-003, P5) and is then checked; if the check fails, nothing is saved or shared.

## Identifiers
App `com.izzatismail.Visi` (exists), widget `com.izzatismail.Visi.widget`, App Group `group.com.izzatismail.visi`, container `iCloud.com.izzatismail.visi` (these three are not registered yet; they wait for the name check, plan U7). The team ID goes in the ignored `Local.xcconfig`, not in this public repo.

## Platform notes
- **Widget fonts:** listed in the widget extension's own `UIAppFonts` (spike S5, simulators only).
- **Saving and photos** (**Approved (2026-12-30), TASK-018**, ADR-003): one app-owned serial writer, off the main thread, with background time to finish; temporary file, `F_FULLFSYNC`, rename, folder sync, photos before the document, with `F_FULLFSYNC` for photos and folders too (untried); ImageIO quality 0.6; strip metadata, including the APP13 block ImageIO writes, before the SHA-256 (ADR-003, P2 to P5).
- **Language:** string catalogs with English and Malay; English is the fallback (GEN-2). Month names are our own strings.
- **Text size:** bundled fonts use `relativeTo:` so they follow the system setting.
- **iPhone Duo:** size classes and window width decide the layout; the fold comes from `reservedRegions`, behind a check for iOS 27.1 in one helper. On older versions the helper answers "no fold". Standard toolbars, because the system may move them to the side.
- **Privacy manifest:** the app ships `PrivacyInfo.xcprivacy` saying it collects nothing, with reasons for the system APIs that need one.
- **Moving `Visi.xcodeproj`:** stays at `ios/Visi/`; `VisiKit` sits beside it.
