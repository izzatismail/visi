# Visi: Design

**Status: Proposed (2026-12-29). Not approved.** Source: [PRD](../01-product/PRD.md), including amendment 1 and the proposed amendment 2 (D45 to D50). See also [user flows](USER-FLOWS.md), [design system](DESIGN-SYSTEM.md) and [mockups](mockups/README.md).

## 1. Direction

"Your photos and your goal, nothing competing." One screen per month, photos first, one goal card in the centre, one large Add button. No streaks, scores or nagging (MON-5). "Not yet" is as calm as the other results (REC-9).

**App and widget:** one look, in light and dark, following the phone. There is no in-app setting (THM-7). The look changes when the phone's setting changes, without restarting.

**Video themes:** Minimal, Warm and Dark apply to exported videos only (THM-1, THM-3). Choosing one does not change the app, and Dark is not the app's dark mode. Minimal is always preselected.

| Video theme | Feel | Surfaces | Goal card | Display font | Transitions |
|---|---|---|---|---|---|
| Minimal | Clean, quiet | White, pale grey card, indigo accent | Square corners, thin border | Plus Jakarta Sans | Short cross-fades |
| Warm | Like a paper journal | Cream, terracotta accent | 20 radius, soft shadow | Fraunces 9pt | Soft cross-fades |
| Dark | Night, photos glow | Near black, periwinkle accent | 14 radius, thin border | Space Grotesk | Fade through black |

Artwork is original: one motif for each of the eight categories and one neutral motif (PHO-10, GEN-7).

**Placeholders:** an empty slot is a greyed landscape, in the same style as the sample pictures, with the category art and a "+" badge (PHO-6; user's change, 2026-12-29). In the app and widget it uses the app's light or dark greys. A video month with no photos uses the same landscape in the chosen theme's colours with the category art and no "+" (REC-24). Values are in the [design system](DESIGN-SYSTEM.md).

## 2. Layouts

Layout follows the window width, never the device model (LAY-2). Two panes from 600 dp/pt wide when each pane can be at least 280 (Proposed), otherwise one column (LAY-6).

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
- Setup, recap, settings and sheets use one centred column, at most 560 wide, placed clear of the fold (Proposed).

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
Photos are on top, the theme's goal card below, then the highlight line. The result chip is left out when results are hidden. A month with no goal but with notes or photos (not empty, REC-15) keeps the card with the month name only: no goal line, result chip, prompt or "no goal" text (Proposed). Its highlight line and photos work as usual, or theme artwork if it has no photos (REC-24). This is a shorter card, not a new layout, so it is not drawn separately. The square month frame and the intro, summary and message screens are drawn (see section 7); timing and motion are not designed yet.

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

- **Size and place:** 200 x 140 dp/pt, centred above the title text. On short screens or at large text sizes the screen scrolls; the animation may shrink but never pushes the buttons off screen (Proposed).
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
- Reduce motion setting removes app transitions (Proposed). Exported videos keep their gentle transitions.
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

### Theme fonts (exported videos only, GEN-9; need a user-approved ADR before design approval)
Used for the month and goal on the video goal card, for video titles and for the "message to yourself" (user, 2026-12-29). Highlight lines, result chips and other video text stay in Plus Jakarta Sans. The app and widget never use theme fonts.

| Video theme | Font | Licence | Coverage of the list above |
|---|---|---|---|
| Minimal | Plus Jakarta Sans (no extra font) | as above | as above |
| Warm | Fraunces 9pt SemiBold, release 1.000 (ADR-001) | <https://github.com/undercasetype/Fraunces/blob/master/OFL.txt> | all except `฿` (falls back); no `✓` |
| Dark | Space Grotesk, Medium and Bold | <https://github.com/floriankarsten/space-grotesk/blob/master/OFL.txt> | all; no `✓` |

None of the three has the `✓` glyph, so the app and videos draw ticks as icons; a tick the user types uses the fallback font.

All three families are available in Penpot with these weights (checked 2026-12-29). The Fraunces coverage check used its 9pt Regular file; the ADR fixes the 9pt SemiBold cut. Using more than one family departs from the project standard, which is why the ADR is needed (D32, D36, GEN-9).

The user accepted these font choices on 2026-12-29 (not approval of the ADR or these documents).

### Widget font
The widget uses the app font where the platform allows, and never a theme font ([ADR-001](../03-architecture/decisions/ADR-001-fonts.md), Proposed). Google's documentation says Glance, Android's widget toolkit, supports system fonts but not custom app fonts (checked for the ADR). Whether an older-style RemoteViews widget can use a bundled font is **unverified**; the technical plan tests it. If it cannot, the Android widget uses the system font (accepted, GEN-8). Drawing text as a picture to keep the font would break system text size and screen reading, so it is not recommended.

## 7. Mockups

Saved images and their checksums: [mockups/README.md](mockups/README.md), 101 images, local only. Penpot pages: `1 Setup`, `2 Month`, `3 Widget`, `4 Recap and video`, `5 Backup and settings`, `6 Large text and dark`, after `Components`.

The user accepted the look, the 2x2 card, the video themes, the placeholder grey strength and cutting long goals with "…" (2026-12-29). This is not approval of these documents or images.

**File name suffixes (accepted exception to the project standard, user, 2026-12-29):** app and widget screens end `-light` or `-dark`; video theme screens end `-minimal`, `-warm` or `-dark`. The `video-` prefix keeps the Dark theme apart from dark mode.

**Light and dark coverage.** Dark mode changes only the colour tokens, so most screens are drawn in light only. Dark is drawn where colour carries risk: the month (3x3, 2x2 with empty slots, unfolded), the widgets, a sheet, a settings list, the recap choices (chips and switches), an error banner and a destructive dialog. Every other screen uses the same components and tokens in dark.

**Video frames.** Intro, summary and message are drawn in one theme each; they differ between themes only in tokens and display font. A month with no photos is drawn in all three.

**Large text.** At large sizes the goal card grows over neighbouring tiles and stays centred; the screen scrolls and Add stays pinned. Settings rows grow and wrap. The images show the top of each scrolled screen.

**Bahasa Malaysia.** Sample wording only, to check that longer text fits; the product owner checks the wording. The theme names Minimal, Warm and Dark stay in English (user, 2026-12-29; PRD D47, amendment 2 Proposed). No Malay version of the delete dialogs is drawn.

**Wording.** On-screen text is Proposed draft copy, except the video title "My year in goals" and the message heading "To me", which the user accepted on 2026-12-29.

**Confirm dialogs (user, 2026-12-29).**
- Delete all: title "Are you sure?"; body "Your goals, notes, photos, results and settings on this phone will be deleted. This cannot be undone." With "Delete it too" chosen, the body adds "and your copy in Google Drive too" (iCloud on iPhone). "Keep it" is listed first and preselected (D45, Proposed), the same order as "Keep the copy" elsewhere.
- Replace a cloud backup: "Replace it with this phone's data", then a confirm dialog "Replace the backup?".
- Disconnect Google Drive (Android): keep (preselected) or delete the copy, then "Disconnect".
- Delete goal (D46, Proposed): title "Delete this goal?"; body "Its category and result will also be removed. Notes and photos for this month are kept. This cannot be undone." (user: remove category and result, keep notes and photos).

**Components.** Switch, chip, radio, settings row, banner, dialog and the Travel empty slot are registered in light and dark, and screens use instances of them. Still plain drawings, because their content differs from the component: sheets, banners with no action or two actions, the dialogs that hold choices, and some large-text settings rows.

**Input rules (user, 2026-12-29; PRD amendment 2, Proposed).** The message to yourself has a counter and stops at 80 characters. Save is disabled when a goal is erased to empty. A category is saved only with a goal. "Set result" shows only for a month with a goal.

**Video photo choice.** In "What goes in", each month has a photo chooser for the full and short video; turning a photo off leaves it in the month (REC-5, REC-4).

**Fraunces cut.** Warm uses Fraunces 9pt SemiBold, release 1.000 (ADR-001; user chose it "as mocked", 2026-12-29).

**Not drawn:** system screens (pickers, permission prompts, share sheets, date and time pickers); the iCloud Backup screen on iPhone; loading states; the licences list; the privacy policy page; the widgets' data-unavailable state; iPhone Duo, Fold8 and Fold8 Ultra device shapes, folded and unfolded; square versions of the intro, summary and message frames; video motion and timing.
