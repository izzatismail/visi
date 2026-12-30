# ADR-008: Month picture ("Save this month")

Status: **Proposed (TASK-019), awaiting user approval.** Every decision here is Proposed. The requirements ([PRD](../../01-product/PRD.md) section 8.1) and the design ([DESIGN.md](../../02-design/DESIGN.md) section 8) are already Approved. Sources: [research log](../RESEARCH-LOG.md), R41 to R49.

## Context
- One month becomes one still picture, saved to the phone's photos or shared (SAV-1 to SAV-21).
- It looks like the video's month scene, but its layout differs: the text comes first and the photos take what is left.
- Android 10 video is unverified (ADR-005). A still picture uses no video encoder.

## Decision

### 1. One set of drawing parts, two layouts
- The video renderer (B13) is written as **parts** that take a rectangle, a text size and the theme: cropped photo, goal card, result chip, highlight line, placeholder art. The video month scene and the month picture both use them. There is no second renderer and no web view or screen capture.
- **Layout** is pure logic in `domain` (`BuildMonthPictureLayoutUseCase`), the same on both platforms and checked by shared fixtures. It asks for text heights through a small interface, so fixtures can supply fixed heights.
- The app draws **one** full-size picture off the main thread. The preview shows it scaled down, and the same picture is encoded for Save and Share. So the preview is what is saved (SAV-15).
- Media3 and `AVAssetWriter` are not used. **No new dependency.**
- The theme passes `IsStyleUnlockedUseCase`, as videos do (THM-4).

### 2. Layout rules
The numbers are those approved in DESIGN.md section 8. In order:
1. Measure title, goal, chip and line at the first size step. Photo height = what is left inside the margins and gaps.
2. If it is under the minimum (200 square, 360 vertical), use the next step. At 18/18, accept what is left, down to the **floor of 140**.
3. For one, two and three rows, never more than there are photos: spread the photos evenly, extras in the lower rows, and take the lowest average of |ln(width / height)| over all photos. Differences up to 0.000001 count as a tie, and fewer rows win.
4. With no photos, the placeholder takes the photo area.

Checked by calculation on 2026-12-30: with a photo area of 500 x 230 (square) this rule gives exactly the design's square table, and with 480 x 440 (vertical) exactly its vertical table.

**Below the floor.**
- In a **required test case** (section 3): the build stops and goes back to the user, as approved.
- **In the user's hands**, a few rare characters are so wide or tall that 80 of them cannot fit even at 18. DESIGN.md does not say what happens then. Proposed: go below 18, one unit at a time to 8, for goal and line only, until the photo area is 140 again. Text is still whole and nothing overlaps. If 8 is not enough, the approved "Couldn't make the picture" state is shown. This changes the approved smallest size for those cases only, so it needs the user's choice.

### 3. Text in any script
- **Fonts:** the chain of ADR-001: theme font, Plus Jakarta Sans, system font. Spike S1 showed it draws `฿`, `✓`, emoji, Chinese, Tamil and Jawi without missing-character boxes in video on API 30 and 37 and iOS 26.0 and 27.3; on API 29, still frames also had the right fonts and no missing characters. **Not shown:** whether 80 characters of these fit this picture, and any real phone.
- **Line height:** a line is as tall as the design's line height or the fonts really used in it, whichever is larger. The spike did not do this: its Android code left the fallback setting off and its iOS code fixed the line height. Android: `StaticLayout` with `setUseLineSpacingFromFallbacks(true)` (off by default, R46). iOS: Core Text with a minimum line height and **no maximum**. The video uses the same text part, so B13 must do this too.
- **Breaking:** at spaces first; a word wider than the line breaks at a whole visible character. No hyphens, no "…". Both platforms are tested for this, not assumed.
- **Direction:** from the first strong letter, so Jawi runs right to left. Alignment follows the mockup.
- **Same text, small differences:** system fonts differ between phones, so line breaks, and sometimes the size step, can differ. The rules above hold on each phone.
- **Required tests:** square, 9 photos, 80-character goal and line, result and year, in Chinese, Tamil, Jawi, emoji, and text with no spaces; also the English, Malay and widest-Latin cases of DESIGN.md; all three themes; on API 29 and 37 and iOS 26.0 and 27.3. The design review's lowest estimate is 156 (emoji), only 16 above the floor, and it was made with macOS fonts. **This is the main risk, so it is tested before any screen is built (B21).**

### 4. File
| | Proposed |
|---|---|
| Size | 1080 x 1920 or 1080 x 1080 pixels, the same as the video and the approved minimum (SAV-8) |
| Type | JPEG, sRGB, opaque. First quality to try: Android 95, iOS 0.85. B21 sets the final values by looking at text edges on both; the two scales are not comparable (ADR-003). Target under 5 MB; expected about 1 MB (inferred) |
| Name | `Visi-2026-03.jpg`: year and month only. The phone may add a number if the name is taken |
| Metadata | Drawn from pixels, so nothing comes from the original photos. Android wrote no metadata blocks in spike S4. iOS does, so the encoded file goes through the same allowlist step as stored photos (ADR-003, P5). A test on both platforms reads the final bytes: no GPS, device, capture time, XMP or IPTC |

The phone's photo library records for itself when a picture was added. That is not in Visi's file, and Visi sets no date or place.

### 5. Saving to the phone
The encoded bytes stay in memory. **Save writes no temporary file.** Success is shown only after the last step.

| | Android 10 to current | iOS 26.0 and later |
|---|---|---|
| Permission | None (R41). `WRITE_EXTERNAL_STORAGE` and `READ_MEDIA_IMAGES` are not declared | Add-only. Asked only on "Save to phone". `NSPhotoLibraryAddUsageDescription` in both languages; `NSPhotoLibraryUsageDescription` is **not** added (R43) |
| Steps | Insert into `MediaStore.Images` on the primary volume, folder `Pictures/Visi`, marked `IS_PENDING`; write; clear the mark | `PHAssetCreationRequest` with the bytes and the file name, in one change |
| Why these | Other apps cannot open a pending item (R42) | Adds our exact bytes; making it from an image object could re-encode it. No Visi album: Apple does not say add-only access is enough, and developers report a wider permission question (R44) |
| Failure | Delete the pending item, then show the message | Photos adds all or nothing (inferred from Apple's change block; tested) |
| No space | "Not enough storage" for a no-space error | The same for `PHPhotosErrorNotEnoughSpace` |
| App killed half-way | At the next app start, delete Visi's own pending pictures in that folder. Until then no other app can open them; Android itself removes them after about 7 days (R42) | Nothing to clean |
| Refused | Cannot happen | The approved message with Open Settings and Share |

- Leaving the screen does not cancel a save: it runs in a scope owned by the app, and on iOS with background time. Its result shows on the screen returned to.
- Save is disabled while it runs, so a double tap makes one copy.

### 6. Sharing and the temporary file
- **Only Share** writes a file: into a new, randomly named folder inside `work/picture/`, in the cache (Android) or `tmp` (iOS). Neither place is in a backup, a transfer or the export file.
- **Android:** `ACTION_SEND`, type `image/jpeg`, read-only access to that one file through `FileProvider` (in AndroidX `core`, which `core-ktx` already brings in; not exported). It may serve named subfolders only, never the whole `work/` folder. No title, subject or text is sent.
- **iOS:** the system share sheet with the file address only.
- **When it is deleted:**
  - iOS: when the share sheet reports it has finished (R45).
  - Android gives no signal that the other app has finished reading. So: on the next share, or when Visi returns to the front and the file is over one hour old. One hour is judgement.
  - Both: at the next app start, and by "Delete all".
- **"App start" means the first screen of a new process, not `Application.onCreate`.** If Visi was stopped while another app reads the file, Android starts Visi's process again to serve it, and `Application.onCreate` runs first (R47). Cleaning there would delete the file being read. The architecture document says `work/` is "emptied at start"; this makes that exact.

### 7. Photos, memory and Android 10
- The run holds a fixed copy of the month and blocks photo clean-up, like an export (ADR-003, rule 6).
- **Damaged or missing:** before drawing, every chosen photo must exist, match its SHA-256 name and decode. All bad ones are collected and named together (SAV-12). The hash also catches a cut-off file that a decoder would half draw.
- Photos are decoded one at a time, only the cropped part, at the smallest size that still covers the tile, then released.
- **Memory, by calculation:** a vertical picture is 8.3 MB. With the old one still on screen and one decoded photo of up to about 20 MB, the peak is about 40 MB. On Android 8 and later these pixels are outside the app's Java heap (R48), so the 48 MB heap seen on the API 29 emulator is not the limit. Not measured; B21 measures it on API 29.
- Changing a choice cancels the drawing under way; only the newest result is shown. Running out of memory shows "Couldn't make the picture".
- **Android 10:** drawing still frames works on the API 29 emulator (S1). Saving a picture on it is **unverified**: the spike had no video to save. B22 tests it. A failure of Android 10 video in B13 does not block this feature.

### 8. Choices
Shape, theme, line, photos and result live in memory only, so folding and rotating keep them. Leaving the screen, or the phone stopping the app, loses them (SAV-18). They are never written to disk, saved state or logs (PRI-3).

## Store and privacy wording
No new data collection, network use, account or library, so no new privacy answer is expected. To carry into B19 and the launch plan:
- **Privacy policy (PRI-4):** say that pictures and videos the user saves go to the phone's photos, where the user's own photo backup (Google Photos, iCloud Photos) may copy them; that shared ones go to the app the user chooses; and that "Delete all" removes neither.
- **Google Play data safety:** data processed only on the phone need not be declared as collected. Passing data to another app counts as sharing, but an action the user starts, expecting the sharing, is exempt (R49).
- **Apple App Privacy:** data processed only on the device is not "collected" (R49).
- **iPhone permission text, new wording:** "Visi adds the pictures and videos you save to your photos. It can't see your other photos." Malay: "Visi menambah gambar dan video yang anda simpan ke foto anda. Visi tidak boleh melihat foto anda yang lain." The product owner checks both. It covers recap videos too.
- Store listings must not call the feature a paid extra (D72).

## Alternatives
| Option | Why not |
|---|---|
| Export one frame of the video | Its layout cuts long text and splits photos over several screens; fails SAV-6 and SAV-21 |
| Capture a Compose or SwiftUI view | Depends on screen, text size and dark mode; breaks SAV-10 and SAV-19 |
| Larger picture, such as 1620 x 2880 | Sharper text on some phones, but over twice the memory, and many apps shrink shared pictures. Can change later without a design change |
| PNG | No blur around text, but several times larger with 9 photos (from memory, unverified) |
| HEIC | Not every Android phone can write it (ADR-003) |
| Save to photos first, then share that item | Leaves a copy the user did not ask for |
| `ACTION_CREATE_DOCUMENT` on Android | Asks where to save, and the file may not appear in the gallery |

## Consequences
- B13 must build drawing parts, not one fixed video scene.
- Saving, sharing and the highlight line sheet are built here first (B22) and reused by the video (B14).
- ADR-001 needs its amendment 1 before B21.
- If a required script fails the floor, B21 stops and the design comes back to the user.
