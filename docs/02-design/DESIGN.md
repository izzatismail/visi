# Visi: Design

**Status: Proposed (2026-12-29). Not approved.** Source: [PRD](../01-product/PRD.md). See also [user flows](USER-FLOWS.md) and [design system](DESIGN-SYSTEM.md). No mockups exist yet.

## 1. Direction

"Your photos and your goal, nothing competing." One screen per month, photos first, one goal card in the centre, one large Add button. No streaks, scores or nagging (MON-5). "Not yet" is as calm as the other results (REC-9).

| Theme | Feel | Surfaces | Goal card | Placeholder art | Video |
|---|---|---|---|---|---|
| Minimal | Clean, quiet | Near white, white cards, indigo accent | White, 12 radius, thin border | Flat line art per category | Plain cuts with short cross-fades |
| Warm | Like a paper journal | Cream, terracotta accent | Off-white, 20 radius, soft shadow | Filled shapes in clay and sand | Soft cross-fades |
| Dark | Night, photos glow | Near black, lifted greys, periwinkle accent | Dark grey, 16 radius, thin border | Line art in muted tones | Fade through black |

Layout, type sizes, spacing and wording are the same in all themes. A theme changes colours, card shape, display font, placeholder art and video style (THM-3). Artwork is original: one motif for each of the eight categories and one neutral motif (PHO-10, GEN-7).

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
- Setup, settings and sheets use one centred column, at most 560 wide, placed clear of the fold (Proposed).

### Goal card
Always centred, never draggable (MON-3, D6), on an opaque surface so text stays readable over any photo. In 3x3 it is the centre tile. Long goals are cut at 4 lines on the card; tapping shows the whole goal. At large text sizes the card grows over neighbouring tiles, staying centred. In single view it can cover the middle of a photo; pinch to crop lets the user move the subject.

### Widgets (WID-1 to WID-6)
```
Small                 Medium
+----------------+    +------------------------------+
| (photo)        |    | (photo)      |  MARCH        |
|  MARCH         |    |              |  Run 5 km     |
|  Run 5 km      |    |              |               |
+----------------+    +------------------------------+
Hidden: month name on the theme background only.
```
Text sits on a solid theme panel, not directly on the photo. The goal is cut at 2 lines (small) and 3 lines (medium).

## 3. Platform differences (GEN-3)

| Area | Android | iOS |
|---|---|---|
| Back | System back gesture or button | Back button and edge swipe |
| Sheets, dialogs, date and time pickers, keyboard | System | System |
| Photo picker, camera, permission prompts | System | System |
| Share and file save | System share sheet and document picker | Share sheet and Files |
| Cloud backup | Google Drive, account permission, Disconnect (BAK-28) | iCloud, no Disconnect |
| Delete all wording | Standard | Also mentions iCloud device backup (BAK-23) |
| Widget frame | Launcher sets corner shape and size steps; adding follows Android | WidgetKit sizes; iOS tinted or clear home screen modes may recolour it (to verify) |
| Widget font | May have to use the system font (see section 6) | Theme's app font |
| Accessibility service | TalkBack | VoiceOver |
| Text rendering, haptics | System | System |

Checked against Material, Apple's guidelines and web conventions from design knowledge, not a fresh page-by-page review: touch targets are at least 48 (above Apple's 44 pt), primary action is at the bottom, destructive actions need confirmation. There is no web version.

## 4. Light and dark (PRD Q5)

Recommended: the app shows only the chosen theme and ignores the phone's light or dark setting. The user picked a look; Dark is one of the three. The app sets system bar and keyboard appearance to match the theme where the platform allows. System share sheets and permission prompts may still follow the phone.

## 5. Accessibility basics

- Text contrast at least 4.5:1, control outlines at least 3:1. Token pairs are measured in the design system.
- System text size up to the largest setting: text wraps, screens scroll, the Year grid drops to fewer columns (GEN-4).
- Every gesture has a button: month arrows (swipe), "Move earlier / Move later" (drag), zoom buttons (pinch).
- Screen reader labels: "March goal: Run 5 km, result Partly"; "Photo 3 of 9"; "Empty slot, add photo"; placeholder art is decorative (GEN-5).
- Results use icon plus word, never colour alone. No cross or warning colour for "Not yet" (REC-9).
- Reduce motion setting removes app transitions (Proposed). Exported videos keep their gentle transitions.
- Layouts allow for longer Bahasa Malaysia text; no fixed-width buttons.

## 6. Font proposal

Licences were read from each font's upstream repository on 2026-12-29 (SIL Open Font License 1.1: allows commercial use and bundling in apps; the copyright notice and licence must travel with the font; the font may not be sold on its own). No Reserved Font Name is declared in any of the four copyright lines. Character coverage was read from the Regular file on the repository's main branch (Inter: the variable file). **Availability in Penpot: Unverified** (plugin not connected).

### App interface font (GEN-8): Plus Jakarta Sans
- Source and licence: <https://github.com/tokotype/PlusJakartaSans/blob/master/OFL.txt> (latest release 2.7.1).
- Weights: ExtraLight to ExtraBold with italics, static and variable. Ship Regular 400, Medium 500, SemiBold 600, Bold 700.
- English and Bahasa Malaysia: both use the basic Latin alphabet, which is covered.
- Currency: the app shows none in version 1. Users may type some; `$ € £ ¥ ₹ ฿ ₱ ₫ ₩ ₺` are covered, and "RM" is ordinary letters.
- Gap: no `✓` glyph, so ticks are drawn as icons. Emoji and other scripts (for example Chinese, Tamil, Jawi) use the system fallback, on screen and in video.
- Why: friendly but plain, good at small sizes, suits a journal.
- Alternative: Inter (<https://github.com/rsms/inter/blob/master/LICENSE.txt>, 4.1): wider coverage including `✓`, more neutral.

### Theme fonts (GEN-9; need a user-approved ADR before design approval)
Used only for display text: month name and goal on the card, and video titles. Buttons, notes, lists and settings stay in the app font.

| Theme | Font | Licence | Coverage of the list above |
|---|---|---|---|
| Minimal | Plus Jakarta Sans (no extra font) | as above | as above |
| Warm | Fraunces (soft serif) | <https://github.com/undercasetype/Fraunces/blob/master/OFL.txt> | all except `฿` (falls back) |
| Dark | Space Grotesk | <https://github.com/floriankarsten/space-grotesk/blob/master/OFL.txt> | all |

Weights: SemiBold for Fraunces (static cut, optical size to be fixed with the mockups); Medium and Bold for Space Grotesk. The Fraunces check used its 9pt Regular file.

Leaving one family for themes departs from the project standard, which is why the ADR is needed; D32 and P57 already record the intent.

### Theme fonts on the widget
**Recommended: no.** The widget uses the app font and takes the theme's colours. It is small, and extra fonts add weight and risk there. Android caveat: community reports say Android widgets (Glance and RemoteViews) cannot use a bundled font at all. This is **not confirmed from official documentation** and the technical plan must test it. If true, the Android widget uses the system font; drawing text as a picture to keep the font would break system text size and screen reading, so it is not recommended.

## 7. Mockups

**Step 2, first key screens** (to react to before drawing the rest):

| # | Screen | State | Themes |
|---|---|---|---|
| 1 | S05 Month, phone | 3x3, filled | Minimal, Warm, Dark |
| 2 | S05 Month, phone | 2x2, partly filled | Minimal |
| 3 | S05 Month, phone | no goal, no photos | Warm |
| 4 | S05 Month, unfolded | 3x3 and notes | Dark |
| 5 | W1 and W2 widgets | goal and photo; hidden | Minimal, Warm, Dark on one board |

That is seven image sets covering the look, the card over photos, placeholders, two panes and the fonts.

**Later:** setup, sheets and editors, photos, recap and export, settings, backup, delete, large-text and Bahasa Malaysia checks, and the foldable shapes from the brief (iPhone Duo, Fold8, Fold8 Ultra, folded and unfolded).
