# Implementation plan, version 1

Status: **Approved (2026-12-30)**, TASK-017. Claims marked unverified are still to be checked. Spikes S1 to S5 were run on 2026-12-30 (section 5); S6 and S7 are not run. Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**. Text labelled TASK-019 (B21, B22, P12 to P21 and what refers to them): **Approved (2026-12-30), TASK-019**.
Built on: [PRD](../01-product/PRD.md), [design](../02-design/DESIGN.md), [ADRs 001 to 008](../03-architecture/decisions/), [data format](../03-architecture/DATA-FORMAT.md). Commands: [Android](../android/DEVELOPMENT.md), [iOS](../ios/DEVELOPMENT.md).

## 1. How the work runs
- Each build task is one branch and one PR, Android first, then iOS, both verified before review. There is no web version, so web is never affected.
- Every task ends with: format, lint, unit tests, build, project checks, screenshots compared with the mockups in light and dark, English and Malay text, largest text size, and TalkBack or VoiceOver on what changed. On iOS, the changed screens are also opened and used on **iOS 26.0**, the minimum version.
- Sample data only. New on-screen text is added in both languages with the same key; the product owner checks Malay (Q6).
- **Every** task gets the project's standard review before it is closed. "Security" in section 4 marks tasks that also need a security-focused review.

## 2. Decisions

### Decided by the user (2026-12-30)
| # | Topic | Decision | What follows |
|---|---|---|---|
| U1 | Oldest supported phones | **Android 10 and iOS 26.0** | People do not need iOS 27. Costs a second simulator, two iOS versions to check in every task, and one fallback for the fold (ADR-002) |
| U2 | Android reminders | No extra permission. They may arrive up to about an hour late, later in battery saver | ADR-007 |
| U3 | Longest note | **500 characters**, counted as in ADR-004 | PRD NOTE-5; counter on the Note screen (S09), drawn in DT1 |
| U4 | Apple Developer Program, US$99 a year | The user enrols **just before B16** | S7 and B16 wait for it. Please confirm when enrolling that one membership covers all your apps (R32) |
| U5 | Google Cloud project for Drive backup | Yes: a free project, and **no billing account is ever linked** | Before public use it needs a home page and privacy policy (B16) |
| U6 | Missing designs | A design task, DT1 | B12, B13, B16 and parts of B06 and B10 wait for it |
| U7 | App IDs | Check the name "Visi" (LB-3) before B11 or the first real-iPhone run; keep `com.izzatismail.visi` | IDs cannot change after that |
| U8 | The cloud copy is gone, or the account is different | Pause and ask: "Back up again" or "Turn off"; for a new account, "Use this account" or "Turn off" | PRD BAK-30 and BAK-31; new states on S20, drawn in DT1 |
| U9 | A stored photo is damaged or missing | Export stops and names the month and photo. Backup continues if the cloud already holds that photo; otherwise no new backup is made until the photo is removed | PRD BAK-32 and BAK-33; new wording in DT1 |
| U10 | Support email that Google shows to Android users who turn on backup | A separate Visi address on the user's own domain, forwarded to the user, with its own Google Account | Set-up steps in B16. The address is not written in this repo, because nothing in the app or build needs it |
| U11 | A photo chosen for a video is damaged or missing | The preview or export stops and names the month and photo. The user can leave it out of the video, or remove it from the month, and try again | PRD D56 and REC-25; new wording in DT1 |
| U12 | B00 test devices (TASK-018) | Emulators and simulators only | Spike results do not cover real devices |
| U13 | Compose BOM and compile SDK (TASK-018) | Keep BOM 2026.12.00 and compile with SDK 37.1 | ADR-002, B01 |
| U14 | Worst case for spike S4 (TASK-018) | One full 500-character note a day for 20 years; keep the single document | ADR-003 |

**Before the code for U3, U8, U9 and U11:** the matching designs, approved through DT1. The PRD already covers them (amendment 3, Approved 2026-12-30).

### Approved with this plan
1. ADR-002 to ADR-007 and the data format.
2. The dependencies in section 3, all new to the project.
3. **Counting:** each Unicode code point is 1. Letters behave as expected; a flag counts as 2 and a family emoji can count as 7. **Pasting text that is too long** keeps the part that fits, and the counter shows the limit is reached (ADR-004).
4. **Backup uses any connection**, mobile data included; only new photos are sent. The approved Backup screen has no Wi-Fi switch.
5. **Export runs only while the app is open.** Leaving can stop it; the user can retry.
6. **Recap choices are not kept.** Leaving the recap loses hidden months, chosen lines and the message.
7. **The Android widget may change month late,** by up to about an hour, or longer in battery saver.
8. **Android never asks for camera permission**, because it uses the phone's camera app. The drawn "camera refused" screen is for iPhone.
9. **"Keep the copy" on Disconnect:** hidden Drive folder if spike S6 shows the copy survives; otherwise a visible "Visi backup" folder.
10. **Deleted photos stay in the cloud copy** until the first backup at least a day after they were uploaded.
11. **After a failed cloud deletion,** backup cannot be turned on again until the user retries or cancels it.
12. **Two Android phones finishing a backup within the same few seconds:** the later one wins without a question. A change made earlier, for example during a long upload, is noticed and Visi asks (ADR-006).
13. The export file is an ordinary `.zip`.
14. Photos are stored as JPEG, 2048 pixels on the long edge, without HDR.
15. On iPhone, "Save to phone" shows Apple's permission question. If refused, a short message points to Share. This message is new wording.
16. The video timing table in ADR-005.
17. CI on GitHub's free standard runners with the checks listed in the DEVELOPMENT files, and one repo setting: runs from every outside contributor need approval (today only first-time ones do).
18. **iOS 26.0 testing:** automatic checks on GitHub run on iOS 27.2 and only confirm that the code compiles for 26.0. Real tests on 26.0 run on your Mac, unless the CI trial in B01 works. You install the simulator first (about 8 GB). If it cannot be installed, work stops at B00 and the minimum version comes back to you. Without an older iPhone, results are "simulator only".

## 3. Dependencies

All are new to the project and were approved by the user with this plan (2026-12-30). Sizes are library files before shrinking.

### Android, shipped in the app
| Library | Version | Licence | Size | For |
|---|---|---|---|---|
| Compose (BOM), Material 3 | 2026.12.00 (UI 1.13.1, Material 3 1.5.0) | Apache 2.0 | measured in B01 | UI |
| `activity-compose` | 1.13.1 | Apache 2.0 | 0.14 MB | Activity, pickers |
| `lifecycle` (runtime, viewmodel, navigation3 parts) | 2.11.1 | Apache 2.0 | small | ViewModels |
| `navigation3` runtime and ui | 1.2.2 | Apache 2.0 | 0.25 MB | Navigation |
| `window` | 1.5.1 | Apache 2.0 | 0.49 MB, already pulled in by Compose | Fold position |
| `datastore` | 1.3.0 | Apache 2.0 | 0.27 MB | Storage |
| `kotlinx-serialization-json` | 1.13.0 | Apache 2.0 | 0.72 MB with core | JSON |
| `kotlinx-coroutines-android` | 1.11.0 | Apache 2.0 | 1.58 MB core | Background work |
| `media3-transformer`, `media3-effect` | 1.11.2 | Apache 2.0 | about 4.5 MB with 8 parts | Video |
| `work-runtime` | 2.12.0 | Apache 2.0 | 1.26 MB, brings Room | Automatic backup |
| `play-services-auth` | 22.0.0 | Android SDK licence (free, not open source) | 0.20 MB plus parts | Drive permission |
| `lottie-compose` | 6.7.1 | Apache 2.0 | 0.57 MB, brings Okio and AppCompat | Four animations |

`core-ktx` 1.20.0 is already there. `appcompat` and `material` are removed as direct dependencies.

### Android, build and test only
| Tool | Version | Licence |
|---|---|---|
| Kotlin plugins: JVM, Compose, serialization | 2.5.0 | Apache 2.0 (from memory, unverified) |
| Spotless, ktlint | 8.12.0, 1.8.0 | Apache 2.0, MIT |
| JUnit 4 (already there) | 4.13.2 | EPL 1.0 |
| `coroutines-test`, Compose UI test, `work-testing` | as above | Apache 2.0 |

### iOS
| Library | Version | Licence | Size | For |
|---|---|---|---|---|
| Lottie (`airbnb/lottie-spm`, prebuilt) | 4.6.1 | Apache 2.0 | 2.2 MB, 0.8 MB compressed | Four animations |
| ZIPFoundation | 0.9.21 | MIT | about 0.2 MB of source | Export file |

### On the user's machine (installed by the user)
All are system-wide installs, free of charge. By 2026-12-30 the items below, and Android SDK platform 37.1, were installed.
- **iOS 26.0 simulator**, before B00: about 8 GB to download (R34). Commands are in [iOS development](../ios/DEVELOPMENT.md).
- **Android emulator images:** API 29 or 30, one Google Play image of API 31 or later, and a foldable.

### Maintenance and alternatives
Dates are the last release or the last change to the published versions (R31).

| Dependency | Last activity | Alternative, and why not |
|---|---|---|
| Compose, `activity`, `lifecycle` | 2026-12 | Android Views: more code, and the project standard is Compose |
| `navigation3` | 2026-12 | Navigation Compose or hand-written: ADR-002 |
| `window` | 2026-12 | None public for fold position |
| `datastore` | 2026-12 | Own atomic file: about 100 lines to own and test. Room: ADR-003 |
| `kotlinx-serialization-json` | 2026-11 | `org.json`: no types, looser checks |
| `kotlinx-coroutines` | 1.12.0 in preview, 2026-12 | None practical with Compose |
| `media3` | 2026-12 | Hand-written `MediaCodec`: ADR-005 |
| `work-runtime` | 2026-09 | `JobScheduler`: fewer parts, but we would write retry and unique-job rules |
| `play-services-auth` | 2026-08 | Browser sign-in: a redirect to secure and a worse experience |
| Lottie, Android | 2025-10, the oldest here; code changes to 2026-02 | Draw the four animations by hand: ADR-007 |
| Lottie, iOS | 2026-06 | Same |
| ZIPFoundation | 2026-11, one main maintainer | Own ZIP reader: ADR-006 |
| Spotless, ktlint | 2026-11, 2026-12 | Android Studio formatting only: cannot be checked in CI. ktlint 2.0.0 exists but not at the address used here; stay on 1.8.0 |
| JUnit 4, test libraries | JUnit 4 is stable and no longer developed (from memory, unverified) | JUnit 5: Compose UI tests still use 4 (from memory, unverified) |

### Not chosen
Hilt, Room, Glance, Coil, FFmpeg, Google's Drive client, GRDB, any crash, analytics or billing library.

All licences above are listed in the app's Licences screen with the three font notices.

**Save this month** (**Approved (2026-12-30), TASK-019**): **no new dependency, font, tool or install.** `FileProvider` is in AndroidX `core`, which `core-ktx` already brings in; Photos and Core Text are part of iOS.

## 4. Order

| ID | Task | Size | Security | Needs |
|---|---|---|---|---|
| B00 | Spikes S1 to S5 | M | | iOS 26.0 simulator |
| B01 | Project foundations and CI | M | **yes**: backup rules, CI, manifest | |
| B02 | Design foundations | M | | B01 |
| B03 | Data model, rules and storage | L | **yes**: checks for untrusted files, data loss | B01 |
| B04 | Photo import | M | **yes**: privacy, untrusted images | B03 |
| DT1 | Design: video, foldable shapes, new states | M | | |
| B05 | Month screen | L | | B02, B04 |
| B06 | Goal, result and notes | M | | B05, DT1 (note counter, blank note) |
| B07 | Photos and crop | L | | B05 |
| B08 | Year screen | S | | B06 |
| B09 | Setup, reminders and settings | L | | B06, B07 |
| B10 | Export file and restore | L | **yes**: untrusted files | B07, B09, DT1 (wording) |
| B11 | Widgets | M | **yes**: hidden data | S2, U7, B09 |
| B18 | Delete all, on the phone | M | **yes**: destroys data | B10, B11 |
| B12 | Foldables, tablets, split screen | M | | DT1, B09 |
| B13 | Video timeline, renderer, preview | L | | S1, S3, DT1, B07 |
| B21 | Month picture: layout and drawing (Approved (2026-12-30), TASK-019) | M | **yes**: metadata in a file that leaves the app | B13, ADR-001 amendment 1, ADR-008 |
| B22 | Save this month: screens, saving, sharing (Approved (2026-12-30), TASK-019) | L | **yes**: files leave the app, photo permission, temporary files | B05, B06, B07, B12, B21 |
| B14 | Recap screens and video export | L | **yes**: files leave the app | B13; B22 (Approved (2026-12-30), TASK-019) |
| B15 | Next year's goals | S | | B08, B14 |
| B16 | Cloud backup: turn on, back up, restore | L | **yes** | U4, U5, U7, U10, S6, S7, B10, DT1 |
| B17 | Cloud backup: conflicts, account changes, off, disconnect | L | **yes** | B16 |
| B20 | Delete all, cloud copy | S | **yes**: destroys data | B17, B18 |
| B19 | Final quality pass | M | **yes**: permissions, privacy, release build | all |

The table is in working order; IDs are only names. DT1 can start now. B06 needs only its note states, so those are drawn and approved first; the rest of DT1 can follow. If the Apple enrolment (U4) or the Google project (U5) is delayed, only B16, B17, B20 and B19 wait. An "L" task that is too big for one developer run is split before it starts.

**Why B21 and B22 sit there** (**Approved (2026-12-30), TASK-019**): they need B13's drawing parts, and nothing from the video exporter. Doing them before B14 tries saving and sharing first with a small file. If Android 10 video fails in B13 (P9), B21 and B22 can go on.

**Small steps** (one or two files a platform, no new library, not security-sensitive), which can be handed out separately:
- README line "Android comes first, then iOS", which PRD decision D1 replaced (B01).
- Licences screen (B09).
- Privacy policy row in Settings, once the address exists (B19).
- Wording fixes after the Malay review (B19).

## 5. Spikes (B00)
Throwaway code on a branch that is never merged. The result of each is written into the matching ADR. Spikes on a real iPhone use a throwaway app ID, not Visi's (U7). S1, S3 and S5 run on iOS 26.0 as well as 27.3. If a spike fails, its fallback applies; a fallback that changes the design comes back to the user.

| ID | Question | Pass | If it fails |
|---|---|---|---|
| S1 | Does the video pipeline work on both platforms? | A 60 s vertical video, 3 themes, right fonts, cross-fades, made offline in under 60 s on the test devices; plays in the phone's gallery; no missing-character box for `฿`, `✓`, emoji, Chinese, Tamil, Jawi | Android: `MediaCodec` by hand. Fonts: split text into runs ourselves |
| S2 | Can the Android widget use the bundled font? | Shown on the oldest version, a current one, and Pixel and Samsung launchers, also after a restart | System font (already allowed, GEN-8) |
| S3 | Do the four Lottie files play and recolour? | All play, hold the last frame and show dark colours by group name | Separate dark files |
| S4 | Is the single document fast enough? | 20 full years encode and write in under 100 ms; photo sizes near the estimate | One file per year, or a database: new ADR |
| S5 | iOS widget font and Android transfer | Font shows after a restart. Transfer copies `library/`; cloud backup copies nothing (API 30 and 31+) | Font: register it in code. Transfer: custom backup agent |
| S6 | Drive (after U5): does the hidden copy survive when Visi withdraws access? Can it withdraw without knowing the account? Does a background token work? | Copy is found again after reconnecting; `about.get` gives the same account ID each time and a different one for a second account; two heads and a deleted folder are detected | Visible folder (`drive.file`); Google's revoke web address |
| S7 | iCloud (after U4): save, clash refusal, zone deletion, no-account state, copy deleted in iPhone settings, a second iCloud account | Each gives a clear result the app can show | iCloud Documents: new ADR |

S6 and S7 run just before B16. A Samsung phone and an older real iPhone would make S1 and S2 more certain; without them the result is marked "emulator only".

### Spike results (TASK-018, 2026-12-30)
Emulators and simulators only. Details are in the ADRs.

| ID | Result | Left open | ADR |
|---|---|---|---|
| S1 | Passed on API 30 and 37 and iOS 26.0 and 27.3. **Failed on the API 29 emulator** (no usable video) | Android 10 video unverified, check at B13 | 005 |
| S2 | **Failed.** The Android widget uses the system font (GEN-8) | API 30 to 36, Samsung | 001, 007 |
| S3 | Passed. No separate dark files | Following the system dark setting on Android 10; reduce motion | 007 |
| S4 | **Conditional.** Single document kept (U14). **Encode and write only, on both platforms:** Android passes only with a buffered serializer, with no margin, and fails at the 32 MB limit; iOS passes on median. With the stand-in save-time checks, about 100 to 106 ms on Android and 191 to 215 ms on iOS | Real phones; the real validator; changes in ADR-003 | 003 |
| S5 | iOS widget font passed (the system rebuilding the widget by itself after a restart, without the app being opened, was not shown: ADR-001). Android rules passed for what is sent | **Real two-phone transfer unverified**, check before release; API 31 to 36 | 001, 006 |

The starter's Android backup rules send every tested file to a simulated cloud. B01 (step 4) must replace them before any real data exists.

### Additions to build tasks: **Approved (2026-12-30), TASK-018**
P1 to P6 are written out in ADR-003.

| Item | Task | Addition |
|---|---|---|
| (U13, decided) | B01 | Compile with SDK 37.1 |
| P1 | B03, B10 | Streaming, buffered, counted serializer and streaming strict check. Near the 32 MB limit, on both platforms: running out of memory is "save failed"; test a restore and then an edit; if a real Android 10 phone fails, the limit goes back to the user. **Approved (2027-01-02), TASK-023:** on iOS a failed memory allocation cannot become "save failed" (the system ends the app; the old document stays); B19 adds a near-limit load on the oldest supported iPhone, and a failure goes back to the user |
| P2 | B03 | One serial writer owned by the app. Tests: leave the screen during a save, send the app to the background, make rapid edits during a save; none is lost and a failure shows "save failed" |
| P3 | B03, B04, B10 | Write order for documents (B03), photos (B04) and restore (B10), on both platforms; clean-up waits for a successful folder sync. Tests: a failure at each step, including a folder sync and a full disk, keeps the old document and leaves no temporary file after the next start; with a failing folder sync, clean-up runs and deletes no photo (B03). B03 shows that the sync call succeeds on each test version and times it; it cannot show survival of a power cut. If folder sync is unsound on either platform, that and the clean-up rule go back to the user |
| P4 | B04 | iOS JPEG quality 0.6; compare with 0.85 by eye, including night photos |
| P5 | B04 | Strip metadata, using an allowlist, before SHA-256. Test with GPS in EXIF and XMP in the input: neither the stored file nor the thumbnail has any, and there is no IPTC block |
| P6 | B03, B19 | At the U14 worst case: encode + write under 100 ms median (existing limit), and a full save (validate, encode, write, folder syncs) under 300 ms median; the expected document (4 notes a month) under 100 ms median for a full save; on the test emulators and simulators. B03 may first make the validator faster without changing which rules run; if a limit is still missed, stop and return to the user. B19 measures real phones; a full save over 1 second goes to the user. 300 ms and 1 second are judgement, and folder sync time is unknown |
| P7 | B14, or the task that builds S15 and S16 | A finished one-shot animation does not replay when the Android activity is recreated |
| P8 | B01 | Check that the CI runner has SDK 37.1, run the app on an emulator with BOM 2026.12.00, and check the backup rules in the **release** merged manifest |
| P9 | B13, and again in B14 (the exporter) | Show a working video export on Android 10, on a real phone or a different image. If that cannot be shown, the minimum version or the feature goes back to the user |
| P10 | B03 | On API 31 and later the transfer script does not expect a restore into the same rules on one device: it checks what is sent, by restoring into a build of the same app ID without rules. The script refuses any target that is not an emulator and uses sample data only; the no-rules build is for tests only and can never be released. The XML unit test stays. The limit was seen on API 37 only |
| P11 | B19 | Before release: a transfer between two real Android 12 or later phones, and a check with a test Google account that Google's cloud backup receives nothing. A failed transfer blocks release and reopens the custom backup agent. Also save time on real phones, including a low-end Android 10 phone |

### Additions to build tasks for Save this month
**Approved (2026-12-30), TASK-019**.

| Item | Task | Addition |
|---|---|---|
| P12 | B01 | The approved list for the iPhone's add-to-Photos text covers pictures and videos, in both languages (wording in ADR-008). The checks refuse any permission to read photos on either platform |
| P13 | B04 | The step that removes metadata from an encoded JPEG can be reused. Both platforms get it, although Android's stored photos need no change. `FileProvider` has one named root per use; only the camera gets a write grant. Start-up clean-up follows ADR-008, section 7, on both platforms, and the camera waits for it |
| P14 | B05 | The Month screen leaves out the "Save this month" button until B22, although the mockups show it |
| P15 | B13 | The renderer is built as reusable parts, and text lines use the real height of fallback fonts (ADR-005, ADR-008). **First step:** a throwaway check of the text heights for B21's script cases, square and vertical, on API 29 and 37 and iOS 26.0 and 27.3. Under 140 for photos: stop and return to the user. The code is not kept |
| P16 | B14 | Reuses B22's highlight line sheet, saving and sharing, with the same rules for pending items, temporary files, file names and share text |
| P17 | B18 | Uses the approved wording "Videos, month pictures and export files you already saved or shared are not removed." Delete all cancels drawing and sharing, waits for a started save to finish or roll back, then empties the whole `work/` folder (ADR-008, section 7) |
| P18 | B19 | The final pass covers S23 to S26 and the store and privacy wording in ADR-008. On a real Android 10 phone and a Samsung phone, if available: save, share, memory and the required scripts; otherwise marked "emulator only" |
| P19 | DT1 | Not needed for B21 or B22: their design is Approved |
| P20 | B10 | The export file uses its own `FileProvider` root, waits for start-up clean-up, and is read-only for the other app. Restore empties `work/` in the order of ADR-008, section 7 |
| P21 | B16 | Background backup never uses `work/` |

## 6. Build tasks

### B01 Project foundations and CI
**Files:** `android/` Gradle files, `domain/`, `AppContainer`, `MainActivity`, manifest, both backup rule files; `ios/Visi/` project, `VisiKit/`, `VisiTests`; `android/CLAUDE.md`, `ios/CLAUDE.md`; `scripts/check-strings.py`, platform check scripts; `.github/workflows/ci.yml`; README.
1. Replace the Gradle wrapper jar with the official 9.6.0 one and check it.
2. Add modules, Compose, Navigation 3, formatters; remove `appcompat` and `material`. Android and iOS open on an empty Month screen.
3. Set iOS minimum to 26.0 (U1), Swift 6 mode, Malay language, test targets, `Local.xcconfig`.
4. Write the real backup rules (ADR-006, section 1).
5. CI: find changed platforms, one job each, and a gate job that fails if a needed job was skipped. iOS builds with minimum 26.0, so the compiler refuses any newer API without a version check, and runs the unit tests and one start-up test on iOS 27.2.
   - **iOS 26.0 trial:** GitHub's Xcode 27 runner has no iOS 26 simulator. Try downloading it in a second job. Keep the job on every iOS pull request if it fits the disk and ends within 30 minutes. If not, those tests run on the development machine before each iOS pull request is closed, and the result is written in the pull request.
6. CI safety: runs on `pull_request`, never `pull_request_target`; no secrets in any pull request job; read-only token; actions pinned by commit; approval required for every outside contributor's run (a repo setting, changed only with the user's approval).

**Accept:** both apps start with no network; BAK-3 rules in the built app; checks run in CI; no INTERNET use yet; GEN-2 fallback to English.
**Tests:** both apps start on their minimum version; backup rules XML; built-app permissions and reachable components against the approved list; string parity; layer rule by the build.
**Risks:** the new `project.xcproj` JSON format is young. If adding targets by hand fails, the user adds them in Xcode with written steps. The runner promises only 14 GB of disk, so the iOS 26.0 trial may fail (R33).

### B02 Design foundations
**Files:** `shared/fonts/`, `shared/artwork/`; `ui/design/`; `VisiKit/VisiDesign/`; `scripts/check-shared.py`.
1. Add the ADR-001 fonts and licences, with checksums.
2. Export the landscape, nine motifs and badge from Penpot to path data; draw them on both platforms.
3. Tokens and text styles by name; buttons, chips, switch, rows, banner, sheet, dialog, text field with counter, empty and error blocks.

**Accept:** THM-7, GEN-7, GEN-8, PHO-10 (artwork). Components match the mockups in both modes and at the largest text size (GEN-4).
**Tests:** every font loads; token values equal DESIGN-SYSTEM.md; shared files match checksums.
**Risks:** Penpot must be open for step 2.

### B03 Data model, rules and storage
**Files:** `domain/`, `VisiDomain/`; `data/library/`; `shared/fixtures/text`, `fixtures/library`.
1. Models, counting and trimming (ADR-004), library checks (DATA-FORMAT), `Clock`.
2. Strict JSON check, the same on both. Store with atomic writes, unreadable-document rule, one shared lock, and photo clean-up (ADR-003, rules 5 and 6).
3. Use cases for goal, result, notes, layout and picks. Year change at midnight and when the app returns.

**Accept:** MON-1, MON-2, MON-5 to MON-8, MON-10 to MON-14, NOTE-4, NOTE-5, PHO-1, PHO-7, REC-15, PRI-3 (safe errors).
**Tests:** all fixtures on both platforms; first start writes an empty document, and stopping the app during the first photo import leaves an app that opens normally; a save that breaks a rule is refused and the stored document is unchanged; editing works during a backup or export; restore and Delete all wait for a running backup to stop; crash between photo and document write; corrupted, newer, empty and **missing** documents: no photo file is ever deleted and no upload is allowed; clean-up does not run during an import, backup, export or restore; one bad fixture per check in DATA-FORMAT.md, including repeated and unknown keys; error text holds no user content; Android transfer script.
**Risks:** two rule sets drifting apart; fixtures are the control.

### B04 Photo import
**Files:** `data/photo/`, `Data/Photo/`.
1. Library picker and camera; several at once, up to the free places.
2. Decode with a size cap, turn upright, sRGB, 2048 pixels, new JPEG, SHA-256, thumbnail.
3. Errors: unreadable, no space, camera refused.

**Accept:** PHO-1, PHO-2, PHO-8, PHO-9, PHO-11, GEN-6.
**Tests:** a photo with GPS in EXIF and XMP gives a stored file with neither; all 8 orientations; HEIC, PNG with transparency, panorama, small image, broken file; original unchanged; the camera's temporary file is gone after success, failure and cancel, and after a forced stop and restart.
**Risks:** memory with very large images; decode at reduced size.

### B05 Month screen
**Files:** `ui/month/`, `UI/Month/`.
1. Header, arrows, swipe, layout switch, grid, centred card, slots, notes list, pinned Add, Add sheet (S06).
2. All states in USER-FLOWS section 3.

**Accept:** MON-3, MON-4, MON-6, PHO-3, PHO-6, PHO-7, PHO-10, GEN-4 (card grows), LAY-6 (one column).
**Tests:** view model for each state; future, current and past month; UI test: swipe and arrows give the same month.
**Risks:** card growth at the largest text; check on the smallest phone.

### B06 Goal, result and notes
**Files:** `ui/goal`, `ui/result`, `ui/note` and iOS equivalents.
**Steps:** S07, S08, S09 with drafts, counters (notes too, U3), prompts and delete questions.
**Accept:** MON-7 to MON-9, MON-12 to MON-14, NOTE-1 to NOTE-5, REC-9 (wording), GEN-5 (goal, note, result).
**Tests:** erased goal disables Save; blank note disables Save; a note of 500 is saved and 501 is not possible; pasting a longer text keeps the part that fits and never cuts an emoji in half; deleting a goal keeps notes and photos; note date limits; draft kept after process death.

### B07 Photos and crop
**Files:** `ui/photos`, `ui/crop` and iOS equivalents.
**Steps:** S10 with drag and "Move earlier / later", swap, delete, three pickers; S11 with pinch, drag and zoom buttons.
**Accept:** PHO-1, PHO-2, PHO-4, PHO-5, PHO-12, MON-9, GEN-5 (add a photo).
**Tests:** picks stay valid after delete and reorder; crop limits; ninth photo kept.
**Risks:** drag and scroll fighting each other; test on both.

### B08 Year screen
**Files:** `ui/year` and iOS equivalent.
**Accept:** MON-5, MON-10, MON-11, S12 states; no counts or "missed" marks.
**Tests:** next year appears only with a goal; first year limit (P4); columns drop at large text.

### B09 Setup, reminders and settings
**Files:** `ui/setup`, `ui/settings`, `ui/reminders`, `reminder/` and iOS equivalents; `shared/fixtures/reminders`.
1. S02 to S04; S18 with rows for later tasks left out until built; S19; Licences.
2. `PlanRemindersUseCase` and scheduling (ADR-007).

**Accept:** SET-1 to SET-6, REM-1 to REM-9, MON-14 in setup. **Approved (2027-01-02), TASK-023:** B09 supplies the real `setupDone` to the library store on both platforms (until then it is fixed at false, so a lost document with no photos is replaced by an empty one).
**Tests:** reminder fixtures; a month-end reminder delivered after midnight is checked against, and opens, the month that just ended; restart, time zone and clock changes; refused permission; tap opens the right month, including a month in a past year; an invalid or out-of-range month opens the current one.
**Risks:** some Android makers stop background alarms; checked on a real phone if available, otherwise unverified.

### B10 Export file and restore
**Files:** `data/exportfile`, `Data/ExportFile`, `ui/exportfile` and iOS equivalent; `shared/fixtures/backup`.
1. Export with warning, save or share. 2. Restore as in ADR-006, section 6.

**Accept:** BAK-6 to BAK-11, BAK-20, BAK-21, BAK-29 (widget part), BAK-32, GEN-5 (exporting).
**Tests:** a file made on each platform restores on the other with the same result; one bad file per rule, plus path escape, duplicate entry, compressed or encrypted entry, too many entries, wrong sizes stated, oversized image, photo with GPS, cut-off file; both platforms list the same entries for the same file; a damaged and a missing local photo each stop the export and are named (U9); stop the app at each step and find the old data intact; no free space.
**Risks:** the highest in the plan. An independent review in a fresh session is recommended.

### B11 Widgets
**Files:** `widget/`, `res/layout`; `VisiWidget/`, App Group.
**Accept:** WID-1 to WID-6, GEN-8, LAY-8 (widget), and safe opening of the month (ADR-007).
**Tests:** with hide on, the snapshot file holds no goal or photo; an unreadable single-view photo shows the placeholder; month change; states in USER-FLOWS section 4; iOS tinted and clear modes, on 26.0 and 27.3; largest text.
**Risks:** launchers differ in size and corners.

### DT1 Design task (product designer, user approves)
- **Video:** motion, arrangements for 1 to 5 photos (vertical) and 1 to 3 (square), up to nine category rows, square intro, summary and message.
- **Shapes:** month screen, setup and recap preview on iPhone Duo, Fold8 and Fold8 Ultra, closed and open.
- **New states and wording:** S20 "the copy is gone" and "different account" (U8); damaged photo in export and backup (U9); note counter at the 500 limit on S09, also after a paste that was cut (U3), and Save disabled for a blank note; saving to Photos refused; S22 when a failed cloud deletion is waiting, and S20 blocked by it; cloud copy not deleted because the account is different; S22 when Visi knows of no cloud copy: no cloud question, and one line saying that a copy made on another phone or before a reinstall is not deleted; S20 and S22 when another phone uses the backup: "Keep it" (preselected) or "Delete it anyway"; S15 and S16 when a photo chosen for the video is damaged or missing: it names the month and photo, and the user can leave it out of the video or remove it (U11, REC-25).

### B12 Foldables, tablets, split screen
**Files:** `ui/month`, a shared window layout helper, sheets; `shared/fixtures/layout`.
**Accept:** LAY-1 to LAY-9, LAY-11.
**Tests:** layout fixtures; fold and unfold with a draft open and the list scrolled; iPhone Duo closed, open and part-folded; iPhone and iPad on iOS 26.0, where the layout comes from the width alone; iPad; split screen; both orientations.
**Risks:** simulators only, unless real devices are available.

### B13 Video timeline, renderer and preview
**Files:** `shared/themes/`, `shared/fixtures/timeline`; `video/`, `Video/`; `ui/preview` and iOS equivalent; Lottie, first used here for the failed preview.
**Accept:** REC-1 to REC-4, REC-8 to REC-11, REC-15, REC-16, REC-19 to REC-25, THM-1 to THM-4, GEN-9, LAY-10, S15 states.
**Tests:** timeline fixtures for full, sparse, one-month, hidden and nine-photo years in both shapes; length limits; theme files; reference frames compared with the mockups; ADR-001 character test; the failed-preview animation in light, dark and reduced motion; a damaged and a missing chosen photo each stop the preview or export and name the month and photo; leaving the photo out lets it finish.

### B21 Month picture: layout and drawing
**Approved (2026-12-30), TASK-019**.
**Files:** `domain/` and `VisiDomain/` (options, layout); `video/` and `Video/` (picture drawing from B13's parts, JPEG encoding); `shared/fixtures/picture`. No screen yet.
1. Layout rules (ADR-008, section 2) with fixtures: size steps, floor, photo rows.
2. Draw all three themes in both shapes; encode; run the metadata allowlist step and check on **both** platforms.
3. **Run the required script cases before anything else is built on this.** If one leaves less than 140 for photos, stop and return to the user.

**Accept:** the drawing part of SAV-3, SAV-4, SAV-6, SAV-8, SAV-9, SAV-10 and SAV-11; SAV-17 (metadata, file name); SAV-19 (picture text in both languages, fixed size); SAV-20 (shape does not depend on the screen); SAV-21; GEN-1, GEN-7, GEN-9, REC-9, THM-1, THM-3, THM-4 for pictures.
**Tests**, on API 29 and 37 and iOS 26.0 and 27.3:
- fixtures: 1 to 9 photos in both shapes give the rows in DESIGN.md; 4 photos with a short goal and no line give 2 by 2 in square; ties; each size step; the floor;
- **required by DESIGN.md** in square, **and the same cases in vertical:** 9 photos, 80-character goal and line, in Chinese, Tamil, Jawi, emoji, and text with no spaces, each with result and year, in all three themes; also English, Malay and the widest Latin case. For each: photo area at least 140 at size 18 or more, all text present, no "…", no missing-character box, no overlap;
- 80 rare wide characters: shrinks below 18 only when 18 fails, uses the first size that fits, never goes below 12, then gives "too wide" and no picture; ordinary text never goes below 18;
- a mix of scripts in one line; Jawi order; a word too long for the line never splits an emoji family or a letter from its marks;
- no goal, no result, hidden result, no line, no photos (category and neutral art), never "+"; "Not yet" as in REC-9;
- the same picture in light and dark mode and at the largest text size;
- the user's crops at zoom 1 and 8, and photo order;
- exact pixel size, sRGB, under 5 MB, neutral name; on both platforms the final bytes hold no GPS, device, capture time, XMP or IPTC; bytes with such blocks added on purpose come out clean, and with the removal step switched off the check refuses them;
- memory at the peak and time to draw on API 29 with nine 2048-pixel photos, and with one 4096-pixel photo; target under 2 seconds on the test devices (judgement);
- compared by eye with the approved mockups on both platforms.

**Risks:** tall fallback fonts (emoji estimate 156 against a floor of 140); system fonts differ between phone makers.

### B22 Save this month: screens, saving, sharing
**Approved (2026-12-30), TASK-019**. Too big for one run: do the screens first (S23 to S26, preview), then saving and sharing.
**Files:** `ui/month` (button), `ui/monthpicture`, a photo library saver and a share helper, `FileProvider` paths, and iOS equivalents; texts in both languages.
1. Button with the fit rule, and the messages for a month not started or empty.
2. Options, full preview, highlight line sheet, photo chooser. Choices are kept in memory only.
3. Save and Share as in ADR-008, sections 5 to 7, with every state in DESIGN.md section 8.

**Accept:** SAV-1, SAV-2, SAV-5, SAV-7 to SAV-10 (choices), SAV-12 to SAV-20, SAV-21 (the "too wide" message), GEN-3, GEN-5 (saving a picture), REC-5 as changed by amendment 4, LAY-2 to LAY-10 for these screens, BAK-22 (temporary files and pending items), BAK-23 (saved pictures stay), PRI-3.
**Tests:**
- screens: every state in DESIGN.md section 8; a month not started wins over empty; a month with only notes gives a picture; Malay button on its own row at 360 wide; opening the screen again gives the starting choices;
- a month of an earlier year, reached through the Year screen, can be saved and shows that year (SAV-2);
- text too wide: the message has no Try again, both buttons are disabled, and changing the text or shape draws again;
- line: a 500-character note is shortened to 80 at a whole word, can be edited, and the note is unchanged;
- photos: two damaged and one missing are all named at once; leave out, remove (month becomes empty), cancel; a cut-off JPEG counts as damaged;
- fast changes of choice show only the last picture; fold, unfold and rotate keep the choices;
- save on **API 29**, 30 and 37 with no permission question; the picture opens in the gallery; a double tap makes one copy; no space; failure at insert, write and publish leaves no item; app killed during the write: the pending item is gone after the next start, and no other picture is touched;
- save on iOS 26.0 and 27.3: first question, allowed, refused, later allowed in Settings; only add-only access is asked. Restricted, set through a stand-in for the permission call: expected result is no system question, the message with Share and Cancel, **no Open Settings**, and Share works;
- "Saved" never appears before the save succeeds; Back while saving finishes it; going to the background while saving;
- share: another app opens the picture and nothing else in the app's folders; no goal, note or line in the file name, title, subject or text; the other app can still read it after Visi's process was stopped; cancel changes nothing;
- iOS share sheet: choose Mail, cancel it, then choose another app from the same sheet, which must still receive the picture; choose "Save Image" with permission not asked, refused and allowed, and **record** whether the system asks. If it asks, the result goes to the user (ADR-008, section 6);
- Android share: the other app can read that one address and cannot write to it or read any other file; only the camera has a write grant;
- no space or an error while writing the shared file: the partial file is gone at once, the right message shows, no sheet opens;
- **start-up clean-up made slow on purpose, with an immediate Save and an immediate Share:** both wait, both succeed, and neither the new item nor the new file is deleted; the same for the camera; leftovers from an earlier process are deleted; clean-up runs once per process, and not on an Android start without a screen or an iOS background launch;
- the temporary file is gone after the next share, after one hour (Android), once the sheet is dismissed (iOS), at the next start and after Delete all, and is never in a backup, transfer or export file;
- Delete all and Restore, each during drawing, sharing and a save: drawing and sharing stop, the save finishes or rolls back first, then `work/` is empty and no pending item is left;
- airplane mode; no log holds user text;
- TalkBack and VoiceOver through the whole flow, spoken preview, announcements; largest text; phone, unfolded, tablet and a short window.

**Risks:** gallery behaviour differs between phone makers; Android cannot say when a shared file has been read.

### B14 Recap screens and video export
**Files:** `ui/recap`, `ui/export`, `video/` exporter and iOS equivalents; the three export animations.
**Accept:** REC-5 to REC-7, REC-10 to REC-12, REC-17, REC-18, REC-22, REC-23, REC-25, THM-5, THM-6, GEN-5 (exporting), S13, S14, S16 states.
**Tests:** a 500-character note trimmed to 80 at a whole word; short video picks (D38); cancel, no space, app left; file has no audio track; saved on Android 10; still frame with reduced motion; a damaged and a missing chosen photo each stop the preview or export and name the month and photo; leaving the photo out lets it finish.
**Risks:** encoder differences between Android phones.

### B15 Next year's goals
**Files:** `ui/nextyear` and iOS equivalent.
**Accept:** REC-13, REC-14, MON-12 to MON-14.
**Tests:** existing goals kept; not offered after that year has ended; reminders follow new goals.

### B16 Cloud backup: turn on, back up, restore
**Before it starts (user):** U4, U5, U7 and U10 done, in this order for Google:
1. Set up forwarding for the support address and send a test mail to it. Google sends a code there.
2. Create a Google Account with that address (R27, R35) and turn on two-step verification.
3. Sign in with it to create the Google Cloud project, or make it an owner or editor of the project. Google offers only the signed-in account's own address as support email. No billing account.
4. Add the Drive API, support email, test users and an OAuth client for the debug certificate.

Also: iCloud container; test accounts, two on each platform.

**About the support address:** a reply sent from the mailbox that receives the forwarded mail shows **that mailbox's own address**. Do not reply from it if the personal address must stay private. The Google Account depends on the domain and the forwarding, so both must be kept.

**Before anyone outside the test list uses it (user):**
1. Home page and privacy policy live on the domain (LB-1), which an owner or editor of the Google project has verified in Search Console (R35).
2. App created in Play Console, and an OAuth client for the Play certificate.
3. Google project moved from "Testing" to production. Until then, backup permission ends after 7 days, so backup over weeks stays **unverified**.

**Files:** `data/backup`, `Data/Backup`, `ui/backup` and iOS equivalent; entitlements; permission list.
**Accept:** BAK-1, BAK-2, BAK-4, BAK-5, BAK-17, BAK-18, BAK-25 to BAK-27, BAK-29 to BAK-31, BAK-33, PRI-1, PRI-2, GEN-5 (backup).
**Tests:** a fake cloud for every step of the protocol: lost connection at each step, full storage, no account, access withdrawn; restore from cloud uses B10's checks; empty app uploads nothing; unreadable document uploads nothing; edits made during a run do not enter it; a photo missing after the head is written is repaired or reported, never called a success; a damaged local photo (U9); copy gone and account changed both pause (U8). By hand with test accounts on both platforms.
**Risks:** background time on iOS is not guaranteed; Drive rules changed in 2026 (R7). An independent review in a fresh session is recommended, as for B10.

### B17 Cloud backup: conflicts, account changes, off, disconnect
**Files:** as B16.
**Accept:** BAK-14, BAK-17, BAK-19, BAK-24, BAK-26, BAK-28, BAK-30, BAK-31, BAK-34.
**Tests:** two installs taking turns; another phone writes the head during a long photo upload, and this phone stops and asks without writing; "turn off and delete" and "Disconnect and delete" work with the right account; with a different account signed in, they delete nothing and say so; stopping the app after the deletion request is saved leaves a waiting deletion that does nothing by itself; a half-finished deletion is completed by Retry; a retry with no network the first time works later; "turn off and delete" asks first when another phone wrote the copy last; after backup is turned off, or a cloud deletion succeeds, turning backup on starts fresh: it reports neither "the copy is gone" nor "different account", and an existing copy leads to the question in BAK-17; data copied by phone transfer or iPhone backup asks first, which proves the install ID did not travel (BAK-19); copy deleted in Google or iPhone settings; signing in with a second account, empty and with its own copy; two heads on Drive; clean-up leaves photos younger than 24 hours; "keep" really keeps (S6); failed deletion offers Retry, does nothing by itself, refuses if account or revision changed, and blocks turning backup on.
**Risks:** overwriting or deleting the wrong copy. An independent review in a fresh session is recommended, as for B10.

### B18 Delete all, on the phone
**Files:** `ui/deleteall`, a use case, and iOS equivalents. No cloud question is shown, because no cloud backup exists yet.
**Accept:** BAK-13, BAK-22, BAK-23, GEN-5 (Delete all).
**Tests:** after it, storage holds nothing of the user's, no alarm or notification waits, the widget is empty; works with an unreadable document; stop half-way and start again.

### B20 Delete all, cloud copy
**Files:** as B18, plus `data/backup`.
**Accept:** BAK-12, BAK-16, BAK-24, BAK-34.
**Tests:** "Keep it" is preselected; cloud failure is never shown as success; Delete all with cloud deletion works with backup on, after "turn off and keep", and on Android after "Disconnect and keep" (permission asked again, then withdrawn); in each case a different account deletes nothing and says so; when the app knows of no copy, no cloud question is shown, nothing in the cloud is read or deleted, and the notice is shown; a first backup stopped half-way, then Delete all with cloud deletion, leaves nothing in the cloud; if that deletion fails and another phone then writes a head, Retry deletes nothing and says the copy has changed; a copy last written by another phone, and another phone's upload with no head yet, are not deleted without "Delete it anyway"; a head that appears during the deletion stops it; after Delete all, a retry still recognises this phone's own copy; "Keep it" leaves the cloud copy and clears the account ID; the waiting deletion follows the rules in ADR-006, section 7.
**Risks:** deleting the wrong copy. An independent review in a fresh session is recommended, as for B10.

### B19 Final quality pass
**Accept:** GEN-1 to GEN-9, BAK-1, BAK-15 (wording), PRI-1 to PRI-5 in the app, LAY-8, LAY-11.
**Steps:** Malay review by the product owner; full TalkBack and VoiceOver run; largest text on every screen; airplane-mode run; every flow on iOS 26.0 and Android 10; release builds with size recorded; permission and privacy manifest check; data safety answers drafted from what the app does; privacy policy link (needs LB-1).
**Approved (2027-01-02), TASK-023:** also load a document near the 32 MB limit on the oldest supported iPhone (ADR-003, P1). A failure goes back to the user.

**After B19, a separate launch plan:** signing, store listings, LB-1 to LB-8, test tracks, CloudKit schema moved to production. Not part of this plan.

## 7. Main risks

| Risk | Answer |
|---|---|
| Video too slow or inconsistent on older phones | S1 first; one renderer; fallback encoder |
| Losing a user's data | Atomic writes, staged restore, never overwrite an unreadable file or another phone's copy |
| "Keep the copy" silently deletes it | S6 before any Drive code |
| Apple enrolment or Google set-up late | Cloud backup is near the end; Delete all on the phone does not wait for it |
| Something works on iOS 27 but not on iOS 26.0 | Compiler check, tests and screen checks on 26.0 in every iOS task |
| Support address stops working | Test the forwarding before B16 and before launch; keep the domain renewed |
| The two apps drift apart | Fixtures, text check, side-by-side screenshots |
| A script does not fit the month picture (Approved (2026-12-30), TASK-019) | Tested in B21 before any screen; back to the user, text never cut |
| Google's Drive pricing changes | No billing account; re-check R7 before B16 and before launch |

## 8. Requirement coverage
Every PRD acceptance criterion is named in a task above, except **SET-7** (withdrawn). LB-1 to LB-8 and Q1 belong to the launch plan.

### Save this month
**Approved (2026-12-30), TASK-019**.

| Requirement | Task |
|---|---|
| SAV-1, SAV-2, SAV-5, SAV-7, SAV-12 to SAV-16, SAV-18 | B22 |
| SAV-3, SAV-4, SAV-6, SAV-11 | B21 |
| SAV-21 | B21, B22 ("too wide" message) |
| SAV-8, SAV-9, SAV-10 | B21 (drawing), B22 (choices) |
| SAV-17 | B21 (metadata, name), B22 (offline, share text) |
| SAV-19, SAV-20 | B21 (picture), B22 (screens) |
| BAK-22, BAK-23 | B18 (P17), B22 |
| All, final check | B19 |
