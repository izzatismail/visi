# Visi: Design

**Status: Approved (2026-12-29, APR-051), except text labelled "Proposed (TASK-019), awaiting user approval".** Source: [PRD](../01-product/PRD.md), including amendment 1 and amendment 2 (D45 to D51), and section 8.1 "Save this month" (approved 2026-12-30). See also [user flows](USER-FLOWS.md), [design system](DESIGN-SYSTEM.md) and [mockups](mockups/README.md).

## 1. Direction

"Your photos and your goal, nothing competing." One screen per month, photos first, one goal card in the centre, one large Add button. No streaks, scores or nagging (MON-5). "Not yet" is as calm as the other results (REC-9).

**App and widget:** one look, in light and dark, following the phone. There is no in-app setting (THM-7). The look changes when the phone's setting changes, without restarting.

**Video themes:** Minimal, Warm and Dark apply to exported videos and saved month pictures (THM-1, THM-3, D66; month pictures: Proposed (TASK-019), awaiting user approval). Choosing one does not change the app, and Dark is not the app's dark mode. Minimal is always preselected.

| Theme (videos and month pictures) | Feel | Surfaces | Goal card | Display font | Transitions |
|---|---|---|---|---|---|
| Minimal | Clean, quiet | White, pale grey card, indigo accent | Square corners, thin border | Plus Jakarta Sans | Short cross-fades |
| Warm | Like a paper journal | Cream, terracotta accent | 20 radius, soft shadow | Fraunces 9pt | Soft cross-fades |
| Dark | Night, photos glow | Near black, periwinkle accent | 14 radius, thin border | Space Grotesk | Fade through black |

Artwork is original: one motif for each of the eight categories and one neutral motif (PHO-10, GEN-7).

**Placeholders:** an empty slot is a greyed landscape, in the same style as the sample pictures, with the category art and a "+" badge (PHO-6; user's change, 2026-12-29). In the app and widget it uses the app's light or dark greys. A video month with no photos uses the same landscape in the chosen theme's colours with the category art and no "+" (REC-24). Values are in the [design system](DESIGN-SYSTEM.md).

## 2. Layouts

Layout follows the window width, never the device model (LAY-2). Two panes from 600 dp/pt wide when each pane can be at least 280 (Approved), otherwise one column (LAY-6).

### Phone (one column)
```
+----------------------------+
| 2026          [recap] [set]|
|  <        March        >   |
|              [1] [2x2][3x3]|
| +--------+--------+------+ |
| | photo  | photo  | photo| |
| +--------+--------+------+ |
| | photo  | MARCH  | photo| |
| |        | Run 5km|      | |
| +--------+--------+------+ |
| | photo  |   +    |   +  | |
| +--------+--------+------+ |
| Result: [ Set result ]     |
| Notes                      |
|  12 Mar  Ran twice...      |
|        [  + Add  ]         |
+----------------------------+
```
The grid is square and the column scrolls. Add stays pinned at the bottom. On a short, wide cover screen (Fold8) the grid shrinks so that the card and Add stay visible without scrolling (LAY-7).

### Unfolded foldable, tablet, iPad (LAY-3, LAY-9, D22)
```
+---------------------------+ | +-------------------------+
| 2026                      | | |          [recap] [set]  |
|  <       March       >    | | | Goal   Run 5 km         |
| +------+------+------+    | | | Result [ Partly ]       |
| |      |      |      |    | | | Notes                   |
| +------+------+------+    | | |  12 Mar  Ran twice...   |
| |      | CARD |      |    | | |  03 Mar  Bought shoes   |
| +------+------+------+    | | |                         |
| |      |      |      |    | | |              [ + Add ]  |
+---------------------------+ | +-------------------------+
                            fold
```
- Nothing sits on the fold or hinge; the gap between panes follows it (LAY-4).
- Nearly square inner screens (Fold8 Ultra): equal panes, grid tiles stay square and photos are centre-cropped to the user's crop (LAY-7).
- Folding keeps month, draft note and scroll position (LAY-5).
- Setup, recap, settings and sheets use one centred column, at most 560 wide, placed clear of the fold (Approved).

### Goal card
Always centred, never draggable (MON-3, D6), on an opaque surface so text stays readable over any photo. In 3x3 it is the centre tile. Long goals are cut at 4 lines on the card; tapping shows the whole goal. Large-text exception to the 4-line cut: at large text sizes the card shows the whole goal, growing over neighbouring tiles and staying centred. In single view it can cover the middle of a photo; pinch to crop lets the user move the subject.

### Video month frame (vertical 9:16)
```
+------------------+
| [photo ][photo ] |
| [ph ][ph ][ph ]  |
| +--------------+ |
| |    March     | |
| |  Run 5 km    | |
| |  [Achieved]  | |
| +--------------+ |
|  Highlight line  |
+------------------+
```
Photos are on top, the theme's goal card below, then the highlight line. The result chip is left out when results are hidden. A month with no goal but with notes or photos (not empty, REC-15) keeps the card with the month name only: no goal line, result chip, prompt or "no goal" text (Approved). Its highlight line and photos work as usual, or theme artwork if it has no photos (REC-24). This is a shorter card, not a new layout, so it is not drawn separately. The square month frame and the intro, summary and message screens are drawn (see section 7); timing and motion are not designed yet.

### Widgets (WID-1 to WID-6)
Same look as the app, light or dark following the phone.
```
Small                 Medium
+----------------+    +------------------------------+
| (photo)        |    | (photo)      |  MARCH        |
|  MARCH         |    |              |  Run 5 km     |
|  Run 5 km      |    |              |               |
+----------------+    +------------------------------+
Hidden: month name on the app surface colour only.
```
Text sits on a solid panel, not directly on the photo. The goal is cut at 2 lines (small) and 3 lines (medium).

### Export and preview animations (S15, S16; user's request, 2026-12-29)
Four original animations made for Visi from its own landscape, sun, hill and path shapes and app colours. Nothing is copied or downloaded, so no third-party artwork licence applies. Files are shared by both apps: `shared/animations/`. Preview: [export-animations.html](previews/export-animations.html) (needs a connection to load the preview player).

| File | State | Play | Length at 60 fps | Still frame |
|---|---|---|---|---|
| `export-progress.json` | exporting | loops | 2 s (120 frames) | 0 |
| `export-done.json` | done, saved | once, then holds | 1.5 s (90 frames) | 89 |
| `export-failed.json` | failed, not enough storage | once, then holds | 1.25 s (75 frames) | 74 |
| `recap-preview-failed.json` | preview failed (S15): a small screen with a play mark tips and comes to rest | once, then holds | 1.25 s (75 frames) | 74 |

- **Size and place:** 200 x 140 dp/pt, centred above the title text. On short screens or at large text sizes the screen scrolls; the animation may shrink but never pushes the buttons off screen (Approved).
- **Tone:** failure is calm, a cloud passing over the sun. No red, cross or warning sign.
- **Reduce motion:** show the still frame, without playing.
- **Screen readers:** decorative and hidden; the text and progress value carry the meaning.
- **Dark mode:** the files hold the light colours. Each colour sits in a group named after its token (`c-slot`, `c-slotArt`, `c-slotLight`, `c-onSlot`, `c-primary`, `c-onPrimary`), and the app overrides fill and stroke colours by that name. Runtime colour override in lottie-android and lottie-ios is **unverified**; the technical plan tests it, and separate dark files are the fallback.
- **Player:** showing these needs a Lottie player library on each platform (lottie-android, lottie-ios). This is a new dependency for the technical plan, which also checks its licence, version and app size.
- **Format:** shapes, transforms, easing and one trim path only; no images, fonts, masks or expressions. The project's [feature table](https://github.com/airbnb/lottie/blob/master/supported-features.md) lists these for Android and iOS. Playback in the two native players is **unverified**.

## 3. Platform differences (GEN-3)

| Area | Android | iOS |
|---|---|---|
| Back | System back gesture or button | Back button and edge swipe |
| Sheets, dialogs, date and time pickers, keyboard | System | System |
| Photo picker, camera, permission prompts | System | System |
| Share and file save | System share sheet and document picker | Share sheet and Files |
| Cloud backup | Google Drive, account permission, Disconnect (BAK-28) | iCloud, no Disconnect |
| Delete all wording | Standard | Also mentions iCloud device backup (BAK-23) |
| Save to phone, month picture (Proposed (TASK-019), awaiting user approval) | No storage or photo permission, no prompt (SAV-16) | System asks for add-only Photos access, only on "Save to phone"; if refused, the app explains, offers Open Settings, and sharing still works |
| Light and dark | Follows the system setting | Follows the system setting |
| Widget frame | Launcher sets corner shape and size steps; adding follows Android | WidgetKit sizes; iOS tinted or clear home screen modes may recolour it (to verify) |
| Widget font | May use the system font if it cannot use the app font (GEN-8) | App font |
| Accessibility service | TalkBack | VoiceOver |
| Text rendering, haptics | System | System |

Checked against Material, Apple's guidelines and web conventions from design knowledge, not a fresh page-by-page review: touch targets are at least 48 (above Apple's 44 pt), primary action is at the bottom, destructive actions need confirmation. There is no web version.

## 4. Light and dark

The app, widget, system bars and keyboard follow the phone (THM-7). Both modes use the same layout, type and components; only colour tokens change. Photos are never dimmed or recoloured.

## 5. Accessibility basics

- Text contrast at least 4.5:1, control outlines at least 3:1. Token pairs are measured in the design system.
- System text size up to the largest setting: text wraps, screens scroll, the Year grid drops to fewer columns (GEN-4).
- Every gesture has a button: month arrows (swipe), "Move earlier / Move later" (drag), zoom buttons (pinch).
- Screen reader labels: "March goal: Run 5 km, result Partly"; "Photo 3 of 9"; "Empty slot, add photo"; placeholder art is decorative (GEN-5).
- Results use icon plus word, never colour alone. No cross or warning colour for "Not yet" (REC-9).
- Reduce motion setting removes app transitions (Approved). Exported videos keep their gentle transitions.
- Layouts allow for longer Bahasa Malaysia text; no fixed-width buttons.

## 6. Font proposal

Licences were read from each font's upstream repository on 2026-12-29 (SIL Open Font License 1.1: allows commercial use and bundling in apps; the copyright notice and licence must travel with the font; the font may not be sold on its own). No Reserved Font Name is declared in any of the four copyright lines. Character coverage was read from the Regular file on the repository's main branch (Inter: the variable file). **Availability in Penpot: checked 2026-12-29.**

### App interface font (GEN-8): Plus Jakarta Sans
- Source and licence: <https://github.com/tokotype/PlusJakartaSans/blob/master/OFL.txt> (latest release 2.7.1).
- Weights: ExtraLight to ExtraBold with italics, static and variable. Ship Regular 400, Medium 500, SemiBold 600, Bold 700.
- English and Bahasa Malaysia: both use the basic Latin alphabet, which is covered.
- Currency: the app shows none in version 1. Users may type some; `$ € £ ¥ ₹ ฿ ₱ ₫ ₩ ₺` are covered, and "RM" is ordinary letters.
- Gap: no `✓` glyph, so ticks are drawn as icons. Emoji and other scripts (for example Chinese, Tamil, Jawi) use the system fallback, on screen and in video.
- Why: friendly but plain, good at small sizes, suits a journal.
- Alternative: Inter (<https://github.com/rsms/inter/blob/master/LICENSE.txt>, 4.1): wider coverage including `✓`, more neutral.

### Theme fonts (exported videos, GEN-9; need a user-approved ADR before design approval)
Used for the month and goal on the video goal card, for video titles and for the "message to yourself" (user, 2026-12-29). Highlight lines, result chips and other video text stay in Plus Jakarta Sans. The app and widget never use theme fonts.

**Month pictures (Proposed (TASK-019), awaiting user approval):** the same theme fonts are used for the month and goal in a saved month picture (SAV-10, P68). No new font. ADR-001 limits theme fonts to exported videos and says any other use needs a change to that ADR, so it needs an amendment approved by the user before this is built.

| Video theme | Font | Licence | Coverage of the list above |
|---|---|---|---|
| Minimal | Plus Jakarta Sans (no extra font) | as above | as above |
| Warm | Fraunces 9pt SemiBold, release 1.000 (ADR-001) | <https://github.com/undercasetype/Fraunces/blob/master/OFL.txt> | all except `฿` (falls back); no `✓` |
| Dark | Space Grotesk, Medium and Bold | <https://github.com/floriankarsten/space-grotesk/blob/master/OFL.txt> | all; no `✓` |

None of the three has the `✓` glyph, so the app and videos draw ticks as icons; a tick the user types uses the fallback font.

All three families are available in Penpot with these weights (checked 2026-12-29). The Fraunces coverage check used its 9pt Regular file; the ADR fixes the 9pt SemiBold cut. Using more than one family departs from the project standard, which is why the ADR is needed (D32, D36, GEN-9).

The user accepted these font choices on 2026-12-29 (not approval of the ADR or these documents).

### Widget font
The widget uses the app font where the platform allows, and never a theme font ([ADR-001](../03-architecture/decisions/ADR-001-fonts.md), Approved). Google's documentation says Glance, Android's widget toolkit, supports system fonts but not custom app fonts (checked for the ADR). Whether an older-style RemoteViews widget can use a bundled font is **unverified**; the technical plan tests it. If it cannot, the Android widget uses the system font (accepted, GEN-8). Drawing text as a picture to keep the font would break system text size and screen reading, so it is not recommended.

## 7. Mockups

Saved images and their checksums: [mockups/README.md](mockups/README.md), 162 images, local only: 101 approved and 61 for Save this month (Proposed (TASK-019), awaiting user approval). Penpot pages: `1 Setup`, `2 Month`, `3 Widget`, `4 Recap and video`, `5 Backup and settings`, `6 Save this month`, `7 Large text and dark`, after `Components`. The last one was `6 Large text and dark` before TASK-019.

The user accepted the look, the 2x2 card, the video themes, the placeholder grey strength and cutting long goals with "…" (2026-12-29). This is not approval of these documents or images.

**File name suffixes (accepted exception to the project standard, user, 2026-12-29):** app and widget screens end `-light` or `-dark`; video theme screens end `-minimal`, `-warm` or `-dark`. The `video-` prefix keeps the Dark theme apart from dark mode.

**Light and dark coverage.** Dark mode changes only the colour tokens, so most screens are drawn in light only. Dark is drawn where colour carries risk: the month (3x3, 2x2 with empty slots, unfolded), the widgets, a sheet, a settings list, the recap choices (chips and switches), an error banner and a destructive dialog. Every other screen uses the same components and tokens in dark.

**Video frames.** Intro, summary and message are drawn in one theme each; they differ between themes only in tokens and display font. A month with no photos is drawn in all three.

**Large text.** At large sizes the goal card grows over neighbouring tiles and stays centred; the screen scrolls and Add stays pinned. Settings rows grow and wrap. The images show the top of each scrolled screen.

**Bahasa Malaysia.** Sample wording only, to check that longer text fits; the product owner checks the wording. The theme names Minimal, Warm and Dark stay in English (user, 2026-12-29; PRD D47, amendment 2 Approved). No Malay version of the delete dialogs is drawn.

**Wording.** On-screen text is Approved draft copy, including the video title "My year in goals" and the message heading "To me", which the user accepted on 2026-12-29.

**Confirm dialogs (user, 2026-12-29).**
- Delete all: title "Are you sure?"; body "Your goals, notes, photos, results and settings on this phone will be deleted. This cannot be undone." With "Delete it too" chosen, the body adds "and your copy in Google Drive too" (iCloud on iPhone). "Keep it" is listed first and preselected (D45, Approved), the same order as "Keep the copy" elsewhere.
- Replace a cloud backup: "Replace it with this phone's data", then a confirm dialog "Replace the backup?".
- Disconnect Google Drive (Android): keep (preselected) or delete the copy, then "Disconnect".
- Delete goal (D46, Approved): title "Delete this goal?"; body "Its category and result will also be removed. Notes and photos for this month are kept. This cannot be undone." (user: remove category and result, keep notes and photos).

**Components.** Switch, chip, radio, settings row, banner, dialog and the Travel empty slot are registered in light and dark, and screens use instances of them. Still plain drawings, because their content differs from the component: sheets, banners with no action or two actions, the dialogs that hold choices, and some large-text settings rows.

**Input rules (user, 2026-12-29; PRD amendment 2, Approved).** The message to yourself has a counter and stops at 80 characters. Save is disabled when a goal is erased to empty. A category is saved only with a goal. "Set result" shows only for a month with a goal.

**Video photo choice.** In "What goes in", each month has a photo chooser for the full and short video; turning a photo off leaves it in the month (REC-5, REC-4).

**Fraunces cut.** Warm uses Fraunces 9pt SemiBold, release 1.000 (ADR-001; user chose it "as mocked", 2026-12-29).

**Not drawn:** system screens (pickers, permission prompts, share sheets, date and time pickers); the iCloud Backup screen on iPhone; loading states; the licences list; the privacy policy page; the widgets' data-unavailable state; iPhone Duo, Fold8 and Fold8 Ultra device shapes, folded and unfolded; square versions of the intro, summary and message frames; video motion and timing.

## 8. Save this month

**Proposed (TASK-019), awaiting user approval.** PRD section 8.1 (SAV-1 to SAV-21). Flows and screens are in [user flows](USER-FLOWS.md), tokens and text styles in the [design system](DESIGN-SYSTEM.md).

### Entry and screens
- A secondary "Save this month" button (download icon) sits left of the layout switch on the Month screen, in the same row, so it adds no scrolling. Unfolded, it is in the left pane. At large text sizes it takes its own full-width row above the switch.
- The button stays for a month that has not started or is empty; tapping it explains why (SAV-13, SAV-14). "Not started" wins over "empty".
- One options screen holds the live preview and every choice: shape, theme, highlight line, photos, show result, then Share and "Save to phone". Tapping the preview opens it full size, with the same two actions (SAV-15).
- Nothing chosen here is remembered (SAV-18). The widget has no save action (SAV-20).

### Picture layout
Design frame 540 x 540 (square) or 540 x 960 (vertical), exported at 2x or more (at least 1080 wide, SAV-8).

```
square 540 x 540          vertical 540 x 960
+--------------------+    +------------------+
| [ ][ ][ ][ ]       |    | [    ][    ][   ]|
| [ ][ ][ ][ ][ ]    |    | [    ][    ][   ]|
| +----------------+ |    | [    ][    ][   ]|
| |  March 2026    | |    | +--------------+ |
| |  goal          | |    | |  March 2026  | |
| |  [Achieved]    | |    | |  goal        | |
| +----------------+ |    | |  [Achieved]  | |
|  highlight line    |    | +--------------+ |
+--------------------+    |  highlight line  |
                          +------------------+
```

| Rule | Square | Vertical |
|---|---|---|
| Margins | 20 all sides | 30 sides, 48 top and bottom |
| Gap between blocks | 10 | 24 |
| Card padding (vertical, horizontal) | 12, 14 | 24, 24 |
| Month and year title | 32 | 48 |
| Goal and line size steps (goal/line) | 24/20, 22/18, 20/18, 18/18 | 30/22, 26/20, 22/18, 18/18 |
| Minimum height of the photo area before stepping down | 200 | 360 |

- **Order:** photos (they take all the height the text leaves), goal card, highlight line.
- **Fitting text (SAV-21):** start at the first size step. If the photo area would be under the minimum, step down. At the last step, photos take what is left. Text is never cut and nothing overlaps.
- **Smallest text size: 18 on the 540 frame** (36 px at 1080 wide; about 12 pt when the picture fills a 360-wide screen).
- A line break typed in a goal or line is drawn as a space.
- **Photo rows:** one to three rows, photo counts as even as possible with the extra ones lower down. Choose the number of rows whose tiles are closest to square. Tiles are cropped to fill, using the user's order and crops (SAV-7).

| Photos | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 |
|---|---|---|---|---|---|---|---|---|---|
| Square rows | 1 | 2 | 3 | 4 | 2+3 | 3+3 | 3+4 | 4+4 | 4+5 |
| Vertical rows | 1 | 2 | 1+2 | 2+2 | 2+3 | 3+3 | 2+2+3 | 2+3+3 | 3+3+3 |

- **Left out:** no goal leaves the month and year only on the card, with no result (SAV-11). A hidden or missing result leaves out the chip; no line leaves out the line. No photos chosen shows the theme's placeholder landscape, never a "+".
- **Theme, not phone:** the picture uses the theme's colours and fonts in light and dark mode, and does not follow the phone's text size (SAV-10, SAV-19). The preview has a spoken description, for example "Picture preview: March 2026, goal, result, 9 photos, highlight line".

### SAV-21 check
Square, 9 photos, 80-character goal and line, result and year: passes.

| Case | Size step used | Photo area height |
|---|---|---|
| English, Minimal | 24/20 | 230 |
| Bahasa Malaysia, Minimal | 24/20 | 260 |
| Warm and Dark | 24/20 | 230 |
| Widest 80 characters (words of W and M, "September 2026") | 20/18 | 226 |

Checked in Penpot with sample text. Chinese and other wide scripts, which use the system fallback font, were not tested; by estimate 80 such characters in square reach the last step and leave about 178 for photos. The app build needs to test this with real text measurement.

### States and wording
| Case | What shows |
|---|---|
| Making the preview | "Making your picture…", both buttons disabled |
| Saving | "Saving…" with a spinner, Share disabled |
| Saved | "Saved to your photos." (only after the save succeeds) |
| Save failed | "Couldn't save the picture. Nothing was saved. Try again." |
| No storage | "Not enough storage. Free some space, then try again." |
| Picture not made | "Couldn't make the picture", "Your month has not been changed.", Try again |
| iPhone permission refused | "Visi can't add to Photos", "Allow Visi to add pictures in iPhone Settings. You can still share this picture.", Open Settings, Share, Cancel |
| Damaged or missing photos | All named at once with the month; Leave them out, Remove from March (then the usual delete-photo confirm), Cancel |
| Not started | "June hasn't started", "You can save it from 1 June." |
| Empty | "Nothing to save yet", "Add a goal, photo, note or result to March first." |

A month with only notes or a result is not empty: it gives a picture with placeholder art.

**Delete all (changes approved wording):** "Videos, month pictures and export files you already saved or shared are not removed."

**Bahasa Malaysia sample wording** (for the product owner to check): Simpan bulan ini; Ketik gambar untuk melihat saiz penuh; Bentuk; Menegak; Segi empat; Tema; Baris sorotan; Dari nota; Foto; 9 daripada 9; Tunjuk keputusan; Kongsi; Simpan ke telefon; Mac 2026; Tercapai; Belum lagi. Theme names stay in English (GEN-1). Other new strings are drawn in English only.

**Layouts and modes:** unfolded, the picture is in the left pane and the choices and buttons in the right, with nothing on the fold (SAV-20). Dark mode and large text are drawn for the month button and the options screen; at large text the choices scroll and the two buttons stack and stay pinned.

**Not drawn:** system share sheet and permission prompt; the note picker (the same sheet as the video's); specific foldable device shapes; a Delete all screen with no cloud copy.
