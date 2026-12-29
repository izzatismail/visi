# Visi: Design System (draft)

**Status: Proposed (2026-12-29). Not approved.** Tokens have the same names on Android and iOS; screens use tokens, not raw values. Values may change after the first mockups.

## Colour

| Token | Use | Minimal | Warm | Dark |
|---|---|---|---|---|
| `color.background` | Screen | #FAFAF8 | #FBF3E8 | #121316 |
| `color.surface` | Cards, sheets, goal card | #FFFFFF | #FFFBF5 | #1E2025 |
| `color.text` | Main text | #1B1B1F | #33241C | #F2F2F5 |
| `color.textMuted` | Secondary text | #5C5C66 | #6F5A4D | #B4B6C0 |
| `color.primary` | Add button, links, selection | #2F4BC7 | #9C4221 | #A9B8FF |
| `color.onPrimary` | Text on primary | #FFFFFF | #FFFFFF | #14205C |
| `color.outline` | Control borders | #80808A | #8F7868 | #7E808C |
| `color.danger` | Destructive actions and errors only | #B3261E | #A4261D | #FFB4AB |
| `color.slot` | Empty photo slot | #ECECE8 | #F1E2CF | #2A2D34 |
| `color.onSlot` | Art and "+" on slot | #4A4A53 | #5E4638 | #CBCDD6 |

Result chips use `surface`, `text` and `outline` for all three results, told apart by icon and word.

Measured contrast (WCAG ratio), computed 2026-12-29:

| Pair | Minimal | Warm | Dark |
|---|---|---|---|
| text on background | 16.4 | 13.5 | 16.6 |
| textMuted on background | 6.3 | 5.9 | 9.2 |
| textMuted on surface | 6.6 | 6.3 | 8.1 |
| onPrimary on primary | 7.1 | 6.5 | 7.9 |
| primary on background | 6.8 | 5.9 | 9.7 |
| outline on background | 3.7 | 3.8 | 4.7 |
| danger on surface | 6.5 | 7.1 | 9.6 |
| onSlot on slot | 7.4 | 6.9 | 8.7 |

## Text styles

Sizes are sp (Android) and pt (iOS) at default text size, and scale with the system setting. `display` uses the theme font; all others use the app font.

| Style | Size / line | Weight | Use |
|---|---|---|---|
| `text.display` | 24 / 30 | theme (600 or 700) | Month on the card, video titles |
| `text.goal` | 18 / 24 | theme (500 or 600) | Goal on the card |
| `text.goalTile` | 14 / 18 | theme (500 or 600) | Goal in the 3x3 centre tile and small widget |
| `text.title` | 22 / 28 | 700 | Screen titles |
| `text.heading` | 18 / 24 | 600 | Section headings |
| `text.body` | 16 / 24 | 400 | Notes, settings |
| `text.label` | 14 / 20 | 600 | Buttons, chips |
| `text.caption` | 12 / 16 | 500 | Dates, hints |

On widgets the theme font is not used (see DESIGN.md section 6). Video text has its own scale, set with the recap mockups.

## Spacing, shape, size

| Token | Value |
|---|---|
| `space.xs`, `s`, `m`, `l`, `xl` | 4, 8, 16, 24, 32 |
| `space.gridGap` | 4 |
| `radius.card` | Minimal 12, Warm 20, Dark 16 |
| `radius.photo` | Minimal 8, Warm 12, Dark 10 |
| `radius.button` | full |
| `size.touch` | 48 minimum |
| `size.addButton` | 56 high, at least 160 wide |
| `elevation.card` | Minimal and Dark: 1 border; Warm: soft shadow |
| `motion.standard` | 250 ms; none with reduce motion |

## Components

| Component | Variants | States |
|---|---|---|
| Button | primary, secondary, text, destructive | default, pressed, disabled with reason, working |
| Add button | pinned | default, pressed |
| Top bar | home, sub-screen | default |
| Month switcher | arrows and name | first and last month of stored years |
| Layout switch | single, 2x2, 3x3 | selected, unselected |
| Goal card | centred, 3x3 tile | goal, no goal, with result, long goal |
| Photo grid | single, 2x2, 3x3 | filled, partly, empty |
| Photo slot | photo, placeholder, add | importing, unreadable, selected, reordering |
| Category chip | 8 categories | selected, unselected |
| Result chip | Achieved, Partly, Not yet | none, selected |
| Note row | dated | default, pressed |
| Text field | single line, multi line | empty, focused, filled, error |
| Month tile | Year screen | filled, unfilled, future, current |
| Settings row | link, switch | on, off, disabled |
| Banner | info, error | with action, dismissible |
| Sheet, Dialog | system style, theme colours | confirm, choice |
| Progress | bar, spinner | determinate with Cancel, indeterminate |
| Empty and error block | art, message, action | empty, failed with Retry |
| Widget | small, medium | photo, placeholder, no goal, hidden |

Icons: one original or open-licensed set shared by both platforms; the set and its licence are chosen with the mockups and are not yet checked.
