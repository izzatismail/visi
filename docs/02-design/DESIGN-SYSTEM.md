# Visi: Design System (draft)

**Status: Approved (2026-12-29, APR-051). Text labelled "Approved (2026-12-30), TASK-019" was approved on 2026-12-30 (APR-057).** Tokens have the same names on Android and iOS; screens use tokens, not raw values.

## App colour (app and widget)

Two modes, following the phone (THM-7).

| Token | Use | Light | Dark |
|---|---|---|---|
| `color.background` | Screen | #FAFAF8 | #121316 |
| `color.surface` | Cards, sheets, goal card, widget | #FFFFFF | #1E2025 |
| `color.text` | Main text | #1B1B1F | #F2F2F5 |
| `color.textMuted` | Secondary text | #5C5C66 | #B4B6C0 |
| `color.primary` | Add button, links, selection | #2F4BC7 | #A9B8FF |
| `color.onPrimary` | Text on primary | #FFFFFF | #14205C |
| `color.outline` | Control borders | #80808A | #7E808C |
| `color.danger` | Destructive actions and errors only | #B3261E | #FFB4AB |
| `color.slot` | Empty photo slot | #ECECE8 | #2A2D34 |
| `color.onSlot` | Category art and "+" badge outline | #4A4A53 | #CBCDD6 |
| `color.slotArt` | Hill in the greyed placeholder landscape | #D3D3CF | #3B3F49 |
| `color.slotLight` | Sun and path in the placeholder landscape | #F9F9F7 | #474B56 |

Result chips use `surface`, `text` and `outline` for all three results, told apart by icon and word.

Measured contrast (WCAG ratio), computed 2026-12-29:

| Pair | Light | Dark |
|---|---|---|
| text on background | 16.4 | 16.6 |
| textMuted on background | 6.3 | 9.2 |
| textMuted on surface | 6.6 | 8.1 |
| onPrimary on primary | 7.1 | 7.9 |
| primary on background | 6.8 | 9.7 |
| outline on background | 3.7 | 4.7 |
| danger on surface | 6.5 | 9.6 |
| onSlot on slot | 7.4 | 8.7 |
| onSlot on slotArt | 5.8 | 6.6 |
| onSlot on slotLight | 8.3 | 5.5 |
| "+" (text on surface badge) | 17.2 | 14.6 |

## Video theme tokens (exported videos and month pictures)

Theme data shared by both apps (THM-3). The app and widget never use these. Themes apply to month pictures too (D66, Approved); how the picture uses these tokens is Approved (2026-12-30), TASK-019. No new colour token is added.

| Token | Minimal | Warm | Dark |
|---|---|---|---|
| `video.color.background` | #FFFFFF | #FBF3E8 | #121316 |
| `video.color.surface` (goal card, placeholder) | #F4F4F1 | #FFFBF5 | #1E2025 |
| `video.color.text` | #1B1B1F | #33241C | #F2F2F5 |
| `video.color.textMuted` | #5C5C66 | #6F5A4D | #B4B6C0 |
| `video.color.slotArt` (placeholder hill) | #D6D6D5 | #E2DBD3 | #3C3E44 |
| `video.color.accent` (result chip) | #2F4BC7 | #9C4221 | #A9B8FF |
| `video.font.display` | Plus Jakarta Sans | Fraunces 9pt SemiBold, release 1.000 (ADR-001) | Space Grotesk |
| `video.radius.card` | 0 | 20 | 14 |
| `video.radius.photo` | 0 | 16 | 10 |
| `video.gap.photo` | 6 | 10 | 8 |
| `video.card.edge` | 1 border | soft shadow | 1 border |

Measured contrast, computed 2026-12-29:

| Pair | Minimal | Warm | Dark |
|---|---|---|---|
| text on surface | 15.6 | 14.4 | 14.6 |
| textMuted on background | 6.6 | 5.9 | 9.2 |
| accent on surface (chip border) | 6.5 | 6.3 | 8.5 |

## Placeholder artwork

An empty slot is a greyed version of a landscape picture, never a flat block (PHO-6). Original shapes, the same on both apps.

| Layer, back to front | App and widget | Video |
|---|---|---|
| Sky (fill) | `color.slot` | `video.color.surface` |
| Sun | `color.slotLight` | `video.color.background` |
| Hill | `color.slotArt` | `video.color.slotArt` |
| Path on the hill | `color.slotLight` | `video.color.background` |
| Category art (neutral with no category or goal) | `color.onSlot` line art | `video.color.textMuted` line art |
| "+" | 32 to 48 badge: `color.surface`, `color.onSlot` outline, `color.text` plus | never (REC-11, REC-24) |

Category art is one motif for each of the eight categories and a neutral one (PHO-10): 2 wide lines with round ends (travel has flat ends) and mitred corners. The design file has them as `art / *` components on the `Components` page, shown on the boards `category artwork` and `category artwork in placeholder` (the last six approved 2026-12-31). Both apps draw them from `shared/artwork/artwork.json`.

It is told apart from a photo by being grey only, with line art and, in the app, the "+" badge. The widget has no "+". The art and badge sit where the goal card does not cover them. The badge is a mark, not the only target: the whole slot is tappable and is labelled "Empty slot, add photo".

## Text styles

### App and widget
Plus Jakarta Sans only. Sizes are sp (Android) and pt (iOS) at default text size, and scale with the system setting.

| Style | Size / line | Weight | Use |
|---|---|---|---|
| `text.display` | 24 / 30 | 700 | Large month name |
| `text.goal` | 18 / 24 | 600 | Goal on the large card and medium widget |
| `text.goalTile` | 14 / 18 | 600 | Goal in the 3x3 centre tile and small widget |
| `text.title` | 22 / 28 | 700 | Screen titles |
| `text.heading` | 18 / 24 | 600 | Section headings |
| `text.body` | 16 / 24 | 400 | Notes, settings |
| `text.label` | 14 / 20 | 600 | Buttons, chips |
| `text.caption` | 12 / 16 | 500 | Dates, hints |

### Video
Sizes are for a 540 x 960 design frame and scale with the export size; they do not follow the system text size.

| Style | Size / line | Font and weight | Use |
|---|---|---|---|
| `video.<theme>.display` | 48 / 56 | theme font, 700 (Warm 600) | Month, titles |
| `video.<theme>.goal` | 30 / 38 | theme font, 600 (Dark 500) | Goal |
| `video.<theme>.message` | 30 / 38 | Minimal: app font 600. Warm: Fraunces 9pt SemiBold. Dark: Space Grotesk Medium | Message to yourself, up to 80 characters |
| `video.line` | 22 / 32 | app font, 500 | Highlight line |
| `video.meta` | 18 / 24 | app font, 600 | Result |

### Month picture (Approved (2026-12-30), TASK-019)
Sizes are for the 540-wide design frame and do not follow the system text size. Vertical pictures start with the video styles above (`display`, `goal`, `line`, `meta`). Square pictures add:

| Style | Size / line | Font and weight | Use |
|---|---|---|---|
| `picture.square.<theme>.title` | 32 / 40 | theme font, 700 (Warm 600) | Month and year |
| `picture.square.<theme>.goal` | 24 / 30 | theme font, 600 (Dark 500) | Goal |
| `picture.square.line` | 20 / 28 | app font, 500 | Highlight line |

When long text needs it, goal and line step down to a smallest size of 18 (steps in [DESIGN.md](DESIGN.md), section 8). For rare wide characters only, down to 12 (**Approved (2026-12-30), TASK-019**, same section). Result chip: `video.meta`, icon and word, 2 border in `video.color.accent`, radius 20. Card edge, radii and photo gap follow the theme tokens: Minimal a 1 inner border in `video.color.textMuted` at 30%, Warm a shadow (0, 6, 20 of #33241C at 14%), Dark a 1 border in `video.color.textMuted` at 30%.

## Spacing, shape, size

| Token | Value |
|---|---|
| `space.xs`, `s`, `m`, `l`, `xl` | 4, 8, 16, 24, 32 |
| `space.gridGap` | 4 |
| `radius.card` | 12 (widgets 22) |
| `radius.photo` | 8 |
| `radius.button` | full |
| `size.touch` | 48 minimum |
| `size.addButton` | 56 high, at least 160 wide |
| `elevation.card` | 1 border |
| `motion.standard` | 250 ms; none with reduce motion |

## Components

A disabled button uses a `color.slot` fill with a `color.textMuted` label, and no border or opacity change (measured 5.6 light, 6.8 dark). A disabled icon button, such as the arrow past the latest year, is shown at 38% opacity.

| Component | Variants | States |
|---|---|---|
| Button | primary, secondary, text, destructive | default, pressed, disabled with reason, working |
| Add button | pinned | default, pressed |
| Top bar | home, sub-screen | default |
| Month switcher | arrows and name | first and last month of stored years |
| Layout switch | single, 2x2, 3x3 | selected, unselected |
| Goal card | centred, 3x3 tile | goal, no goal, with result, long goal |
| Photo grid | single, 2x2, 3x3 | filled, partly, empty |
| Photo slot | photo; empty (greyed landscape): tile, 2x2, single, widget | importing, unreadable, selected, reordering |
| Category chip | 8 categories | selected, unselected |
| Result chip | Achieved, Partly, Not yet | none, selected |
| Note row | dated | default, pressed |
| Text field | single line, multi line | empty, focused, filled, at 80-character limit with counter, error |
| Month tile | Year screen | filled, unfilled, future, current |
| Settings row | link, switch | on, off, disabled |
| Banner | info, error | with action, dismissible |
| Sheet | edge to edge, as in the mockups: the system's sheet in app colours on Android, the app's own on iOS (APR-067) | |
| Dialog | the app's own, as in the mockups, on both apps (APR-066) | confirm, choice |
| Progress | bar, spinner | determinate with Cancel, indeterminate |
| Status animation | export progress, done, failed; preview failed (`shared/animations/`) | playing, still (reduce motion) |
| Empty and error block | art, message, action | empty, failed with Retry |
| Video goal card | per video theme | with result, result hidden |
| Save month button (Approved (2026-12-30), TASK-019) | light, dark | default, large text (full width) |
| Month picture (Approved (2026-12-30), TASK-019) | square, vertical; per theme | 1 to 9 photos, no photos, no goal, result or line left out |
| Save options (Approved (2026-12-30), TASK-019) | shape and theme chips, rows, switch, Share and Save to phone | making, saving, saved, failed, no storage |
| Photo chooser (Approved (2026-12-30), TASK-019) | month picture | chosen, left out |
| Widget | small, medium | photo, placeholder, no goal, hidden |

Icons and artwork in the mockups are original simple drawings made for this file; no third-party set is used.
