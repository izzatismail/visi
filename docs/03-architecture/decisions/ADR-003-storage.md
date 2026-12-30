# ADR-003: Local storage

Status: **Approved (2026-12-30)**, TASK-017. Sources: [research log](../RESEARCH-LOG.md). Exact format and limits: [DATA-FORMAT.md](../DATA-FORMAT.md).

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
