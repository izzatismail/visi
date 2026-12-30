# ADR-003: Local storage

Status: **Approved (2026-12-30)**, TASK-017. Sources: [research log](../RESEARCH-LOG.md). Text added by TASK-018 is not covered by that approval; changes it proposes are marked **Proposed (TASK-018)**. Exact format and limits: [DATA-FORMAT.md](../DATA-FORMAT.md).

## Context
- The data is small and personal: at most 12 goals, 108 photos and some notes a year.
- A restore must replace everything or change nothing (BAK-10, BAK-11, BAK-20).
- A file made on one platform must restore on the other, with crops and layouts (BAK-6, BAK-7, D43).

## Decision
1. **One versioned JSON document**, `library.json`, holds all months, goals, notes, photo entries and settings. The same document, in the same format, is the local store, the content of the cloud backup and the content of the export file.
2. The app keeps it in memory and writes the whole file after each change. A write goes to a new file that then replaces the old one, so a crash leaves the old or the new version, never half.
   - Android: Jetpack DataStore with a JSON serializer. iOS: `Codable` and an atomic file write inside an actor.
3. **Photos are separate files**, named by the SHA-256 of their content. The document refers to them. A photo file never changes; a crop is stored as numbers in the document.
4. **Replacing the document is the commit point.** New photo files are written first, then the document. Unreferenced photo files are removed later, under rule 6.
5. **A document that cannot be read is never overwritten by a normal save.** "Unreadable" means damaged, from a newer version, failing the checks, **or missing while setup is done or photo files exist**.
   - S05 shows "Couldn't load this month" with Retry. Restore and Delete all still work.
   - It is **not** "no user data": automatic upload stops until it loads again or is replaced, so a good cloud copy is never replaced from a broken phone (BAK-18).
   - DataStore gives an empty document when its file is missing, so the app checks for the file first.
   - **At the first start, the app writes an empty, valid document before anything else,** and before any photo can be added. An interrupted first import therefore leaves a readable document and a stray photo file, not "Couldn't load".
6. **Photo clean-up** runs only after the document has loaded and passed every check. It never runs while the document is missing or unreadable, or during an import, backup, export or restore. A backup or export blocks **only the clean-up**: the user can keep editing, because the run uses its own snapshot. Restore and Delete all first stop a running backup, then hold everything else until they finish.
7. **Every save is checked with the same rules as an import** (DATA-FORMAT.md), before it is written. So Visi cannot store something its own restore would refuse. Screens prevent this earlier: Save is disabled for an empty goal (MON-13) and for a blank note. If a check still fails, the screen shows its "save failed" state and the stored document is unchanged.
8. Phone-only facts are kept outside the document: setup done, backup suggestion shown, backup status, and an install ID (see ADR-006).

### Photos (GEN-6, PHO-8, PHO-11)
- Import: decode, turn upright, convert to sRGB, scale so the long edge is at most 2048 pixels (never enlarged), and encode a **new** JPEG at quality 85. That is at or above the 1920-pixel minimum.
- Nothing is copied from the original file's metadata, so location, device and time are gone. A test opens the stored file and checks that no EXIF, XMP or IPTC block with location exists.
- The camera's temporary file is deleted after import, also when the import fails or is cancelled, and any left over is deleted at the next start.
- A 512-pixel thumbnail is made for grids. It is not backed up; it can be rebuilt.
- Estimated size: 0.5 to 1 MB a photo, 55 to 110 MB for a full year (Inferred; measured in the spikes).

## Spike S4 results (TASK-018)
Run 2026-12-30 on **emulators and simulators only** (user decision), no real device. The spike code is throwaway and is not in this branch. Release builds. The hosts are a Mac with an M4 and its SSD, so the times **say nothing reliable about flash speed or flushing on a phone**.

**Worst case (decided by the user, 2026-12-30):** "20 full years" means one full 500-character note a day for 20 years. **The single document is kept.** The format itself does not limit the number of notes.

Time to encode and write after changing one note, limit 100 ms, in ms. The figures are for that worst case with every character 4 bytes (16.1 MB). The save-time checks of rule 7 are **not** included.

| Case | Result |
|---|---|
| Android (API 29, 30, 37 with 4 cores), serializer writing straight to DataStore's stream | **Fails:** warm median 122 to 147 |
| Android, same, with a 64 KiB buffer | **Passes with no margin:** warm median 73 to 78, worst single save 100. A slower phone would likely exceed the limit (inferred) |
| iOS 26.0 and 27.3 simulators, `F_FULLFSYNC` + rename | **Passes:** warm median 31 to 45, worst 63 (cold, iOS 26.0) |
| A file at the 32 MB format limit (more than the worst case above) | Android **fails**: median about 150 buffered, and out of memory when saving on the API 29 emulator. iOS passes on median, cold save up to 115 |

- **Memory:** the API 29 emulator gives the app a 48 MB heap. Encoding the 7.3 MB and 16.1 MB documents into one `String` ran out of memory; streaming into the file worked. A real Android 10 phone was not checked.
- **Save-time checks** (a rough stand-in, not the real validator, not optimised): at the worst case 27 ms on Android and 170 ms on iOS. On iOS that is more than the save itself.
- **Photo size at 108 photos:** Android quality 85 gives 64 MB (0.60 MB mean), inside the estimate. iOS ImageIO 0.85 gives 113 MB, just above it; 0.6 gives 60 MB and 0.55 gives 54 MB. Measured on 39 sample photos with few or no night shots.
- **iOS metadata:** ImageIO writes an APP13 block holding an empty IPTC record, which DATA-FORMAT.md does not allow, so a strict check could refuse an iPhone's export. (It also writes a small Exif block without GPS, which is allowed.) Android writes no metadata blocks.

### Changes to this ADR: **Proposed (TASK-018), awaiting user approval**
The text above under "Decision" is unchanged until the user approves these.

1. **Android serializer:** stream into the file through `output.buffered(64 * 1024)`; flush it, do not close it. Never build the document as one `String`.
2. **Both apps:** save off the main thread.
3. **iOS write (decision 2):** write a temporary file, flush it with `F_FULLFSYNC`, then rename it over the old one. It cost 4 to 16 ms (median) more than `Data.write(options: .atomic)`, and whether `.atomic` flushes is not known.
4. **iOS photo quality (Photos):** use ImageIO quality about 0.6, not 0.85. Android stays at 85.
5. **iOS metadata (Photos):** remove the empty APP13 block after encoding, and test that the stored file has no IPTC block at all. The format rule is **not** loosened.
6. **Save-time checks:** measure the real validator on both platforms in B03, and decide there what to do if a save with its checks is too slow.

**Limits left open:** Android has no margin at the worst case and fails near the 32 MB limit. Re-measure on real phones, including a low-end Android 10 phone.

## Alternatives

| Option | Why not |
|---|---|
| Room (Android) with SwiftData or GRDB (iOS) | The usual choice, and better for large data or searches. Here it means two database schemas, two sets of migrations and a third format for export, and a restore has to rewrite tables. Version 1 has no search. Move to it if the spike shows slow saves |
| One JSON file per year | Smaller writes, but a restore is no longer one atomic step |
| Storing originals | Uses several times the space and keeps location data |
| HEIC | Smaller files, but not every Android phone can write it, and export files must open everywhere |

## Consequences
- Every save rewrites the document. Expected size is well under 1 MB a year of notes. The spike tests 20 full years on both platforms; the limit is 100 ms to encode and write.
- Any format change raises the version number and needs an upgrade step on both platforms and a new fixture.
- Photos lose HDR and wide colour.
