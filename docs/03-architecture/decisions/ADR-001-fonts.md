# ADR-001: Fonts

Status: **Approved v1** (2026-12-29, APR-050). · Task: TASK-016 · Text added by TASK-018, including its changes: **Approved (2026-12-30), TASK-018**. Amendment 1 (month pictures): **Proposed (TASK-019), awaiting user approval**.

Labels: **Verified** = checked on 2026-12-29 at the source given (S1 to S7, below). **Unverified** = not confirmed; must be tested or checked. "Accepted by the user" means the choice was accepted during design; it is not approval of this ADR.

## Context
- The project standard ships one bundled font family on all platforms, at the same release, under a licence that allows commercial use and bundling. Leaving it needs an ADR the user approves.
- The PRD allows more: one app font, and theme fonts in exported videos only (D32, D36, GEN-8, GEN-9). All fonts must be licensed for this use (GEN-7).
- The app works offline, so fonts must be in the app, not fetched.

## Decision
1. **App font: Plus Jakarta Sans** on Android and iOS, for the whole interface in light and dark.
2. **Theme fonts, in exported videos only.** They are used for the month, titles, goal, and the "message to yourself" (heading and body; at most 80 characters, PRD D48, Approved). The user chose the theme font for the message body on 2026-12-29, as mocked. It uses only the weights listed in item 4. Highlight lines, results and other video text stay in Plus Jakarta Sans.

   | Video theme | Extra font |
   |---|---|
   | Minimal | none |
   | Warm | Fraunces |
   | Dark | Space Grotesk |

3. **Widget: no theme font.** It uses the app font where the platform allows. The Android widget may use the system font if it cannot use the bundled one (D36, GEN-8).
4. **Same files on both platforms**, from one set in `shared/fonts/`: the unmodified static TTFs below, at one pinned release. No subsetting or conversion. An update changes both platforms together.

   | Family | Release | Files | Size in bytes |
   |---|---|---|---|
   | Plus Jakarta Sans | 2.7.1 | Regular, Medium, SemiBold, Bold | 528,880 |
   | Fraunces | 1.000 | 9pt SemiBold | 64,856 |
   | Space Grotesk | 2.0.0 | Medium, Bold | 232,720 |

   Releases, files and sizes: Verified (S1 to S3).

**No font files are added by this ADR.** They are added in a build task after approval.

### Departures from the one-font standard
| Departure | Reason | Limit |
|---|---|---|
| Two extra families, Fraunces and Space Grotesk | Gives the Warm and Dark videos their own character (D32) | Exported videos only, including any preview of the video |
| The Android widget may use the system font, so it may not match the app | Android's widget toolkit does not support app fonts (below) | Android widget only, and only if the test below fails |

All other parts of the standard still apply: bundled, same release, licence kept, system text size works. Video text is part of the picture and does not follow the system text size.

### Fraunces cut
Fraunces comes in several optical sizes and softness levels. Warm uses the **9pt SemiBold** cut, standard and not "Soft". The user chose it on 2026-12-29, "as mocked"; this is not approval of this ADR.

An earlier draft of this ADR proposed the 72pt cut because Warm uses Fraunces only at display sizes. The 9pt cut is wider with sturdier strokes, and it matches the mockups the user liked. The designer measured the sample goal "Run 5 km without stopping" with the official 1.000 files: about 395 wide in 9pt and 361 in 72pt, against about 393 in the mockup. The first Warm video frame must still be compared with the approved mockup.

## Licence
All three use the SIL Open Font License 1.1 (OFL). Verified in each project's own `OFL.txt` (S1 to S3) and the OFL FAQ (S4).

- Commercial use and bundling in apps are allowed. The fonts may not be sold by themselves.
- Every copy must carry the copyright notice and the licence text.
- No Reserved Font Name is declared in any of the three files.
- Exported videos do not come under the OFL.

What we will do:
- Keep each licence beside its fonts, unchanged: `shared/fonts/<family>/OFL.txt`.
- Ship all three notices and the full licence text inside both apps, readable offline from Settings, Licences.
- Take the Fraunces licence from the project's `1.000` tag, because its release download has no licence file (Verified, S2).
- Record each font file's checksum when it is added, and check that both apps ship the same files.

Copyright notices, as written in the `OFL.txt` files:
- Copyright 2020 The Plus Jakarta Sans Project Authors (https://github.com/tokotype/PlusJakartaSans)
- Copyright 2018 The Fraunces Project Authors (https://github.com/undercasetype/Fraunces)
- Copyright 2020 The Space Grotesk Project Authors (https://github.com/floriankarsten/space-grotesk)

The Fraunces font file itself says 2020. We use the `OFL.txt` wording and leave the file as it is.

## Characters
Verified by reading the character tables of the exact files listed above.

| Characters | Plus Jakarta Sans | Fraunces | Space Grotesk |
|---|---|---|---|
| Basic Latin and Latin-1 (English, Bahasa Malaysia, "RM") | yes | yes | yes |
| `… – —`, curly quotes, `•` | yes | yes | yes |
| `$ € £ ¥ ₹ ₱ ₫ ₩ ₺` | yes | yes | yes |
| Baht `฿` | yes | **no** | yes |
| Tick `✓` | **no** | **no** | **no** |

- **Tick:** the app and videos draw their own ticks as icons, never as text. A tick typed by the user uses the fallback.
- **Text the user types in a theme font:** the goal and the message to yourself. Any character the theme font lacks uses the fallbacks here.
- **Baht in Warm:** use Plus Jakarta Sans for that character, then the system font.
- **Everything else** (emoji, Chinese, Tamil, Jawi): the system font, on screen and in video. It will look different on Android and iOS.
- That fallback works in the video renderer on both platforms was **Unverified** when written; for what spike S1 has since checked, and on which versions, see "Spike results (TASK-018)" below. A missing-character box must never appear in a video.

## App size
- Font files total 826,456 bytes, about 0.8 MB per app before compression. The theme fonts are about 0.3 MB of that.
- The effect on download size is **Unverified**; measure it from release builds.
- The iOS widget may need its own copy of the app font, up to about 0.5 MB more. **Unverified.**

## What the technical plan must test
1. **Android widget font.** Google's documentation says Glance, its widget toolkit, supports system fonts but not custom app fonts (Verified, S5). Whether an older-style widget layout (RemoteViews) can use a bundled font is **Unverified**. Test it on the oldest supported Android version, a current one, and a Pixel and a Samsung launcher. If it is not reliable on all of them, use the system font. Do not draw text as a picture: it breaks text size and screen readers.
2. **iOS widget font.** Apple documents bundled fonts for apps (Verified, S6, S7). Confirm that the font loads in the widget, including after a restart (**Unverified**).
3. **Text size.** App text in the bundled font follows the system setting up to the largest size (GEN-4). Apple documents this for custom fonts (Verified, S6, S7).
4. **Video.** All three themes export offline with the right font on both platforms. Include `฿`, `✓`, an emoji, and Chinese, Tamil and Jawi text in the goal, highlight line and message to yourself, and an 80-character message.
5. **Missing font.** iOS silently shows the system font if a bundled one fails to load (Verified, S6). An automated test must confirm that every bundled font loads.
6. **Licences.** The Licences screen shows all three notices and the licence text with no connection.

## Amendment 1: month pictures
**Proposed (TASK-019), awaiting user approval**. Reason: the PRD now lets a saved month picture use the theme's fonts (GEN-9 as changed by amendment 4, SAV-10, D66, P68), but this ADR limits them to exported videos.

If approved, only this changes:
1. In Decision item 2, "Theme fonts, in exported videos only" is read as "in **exported videos and saved month pictures**, including the preview of each". The same applies to the "Limit" column under "Departures from the one-font standard" and to the last line of "Consequences".
2. In a month picture, the theme font is used for the **month and year title** and the **goal** only. The highlight line and result stay in Plus Jakarta Sans.
3. The same files and weights as item 4: Minimal uses Plus Jakarta Sans Bold and SemiBold, Warm uses Fraunces 9pt SemiBold, Dark uses Space Grotesk Bold and Medium. **No new font, file, weight or licence, and no extra app size.**
4. The fallback rules under "Characters" apply unchanged. A missing-character box must never appear in a picture.
5. Test 4 also covers month pictures ([ADR-008](ADR-008-month-picture.md), section 3).

Unchanged: the app's screens, including the text around the preview, and the widget never use theme fonts.

## Spike results (TASK-018)
Run 2026-12-30 on **emulators and simulators only** (user decision), no real device. The spike code is throwaway and is not in this branch.

| Test above | Result |
|---|---|
| 1, Android widget font (spike S2) | **Failed.** The bundled font showed on the Pixel launcher on API 29 but not on API 37, where the system font was drawn. So the Android widget uses the system font, the fallback already allowed (item 3, GEN-8). No font is bundled for it. API 30 to 36 and Samsung: not tested. Cause: not established |
| 2, iOS widget font (spike S5) | **Passed** on iOS 26.0 and 27.3 simulators, large widget, before and after a simulator shutdown and boot. Listing the fonts in the widget's own `UIAppFonts` works; registering in code also works. A wrong font name fails silently. Not shown: the system rebuilding the widget by itself after a restart without the app being opened |
| 4, video (spike S1) | **Passed** on the API 30 and API 37 emulators and the iOS 26.0 and 27.3 simulators: no missing-character box in the frames looked at, and baht in Warm is drawn by Plus Jakarta Sans. **No video on the API 29 emulator** (still frames drew correctly), so Android 10 video is unverified. See ADR-005 |

Tests 3, 5 and 6 were not part of the spikes.

## Alternatives
| Option | Why not proposed |
|---|---|
| One font everywhere, including videos | Meets the standard and saves about 0.3 MB, but themes would differ only in colour and shape. The user asked for theme fonts. |
| Inter as the app font | Wider character coverage, including `✓` (design document; not re-checked here), but more neutral. The user accepted Plus Jakarta Sans. |
| System fonts | No size or licence work, but Android and iOS would differ and the standard would not be met. |
| Downloaded fonts | Break offline use and the standard. |
| Variable font files | Plus Jakarta Sans would be 182,180 bytes instead of 528,880, but static files are simpler to keep the same in the interface, widget and video renderer. The technical plan may propose a change if size matters. |
| Fraunces 72pt cut | Drawn for large sizes, but narrower and finer than the mockups. The user chose 9pt. |
| Fraunces 1.003 from the main branch | Newer, but not a published release. |

## Consequences
- Three licences to carry and three families to keep in step on two platforms.
- The Android widget will probably not match the app's font.
- Another theme font, or theme fonts outside exported videos, needs a change to this ADR.

## Sources
All accessed 2026-12-29.

| # | Source | Used for |
|---|---|---|
| S1 | <https://github.com/tokotype/PlusJakartaSans/releases/tag/2.7.1> | Licence, files, sizes, characters |
| S2 | <https://github.com/undercasetype/Fraunces/releases/tag/1.000> and `OFL.txt` at that tag | Same |
| S3 | <https://github.com/floriankarsten/space-grotesk/releases/tag/2.0.0> | Same |
| S4 | <https://openfontlicense.org/ofl-faq/> | App bundling, notices, videos |
| S5 | <https://developer.android.com/develop/ui/compose/glance/build-ui> ("Handle text") | Glance font support |
| S6 | <https://developer.apple.com/documentation/swiftui/applying-custom-fonts-to-text> | iOS bundling, text size, silent fallback |
| S7 | <https://developer.apple.com/documentation/uikit/adding-a-custom-font-to-your-app> | iOS bundling, text size |
