# Visi: Product Requirements (version 1)

**Status: Approved (2026-12-29); amendment 1 (D35 to D44) Approved (2026-12-29); amendment 2 (D45 to D51) Approved (2026-12-29); amendment 3 (D52 to D56) Approved (2026-12-30); amendment 4 (D57 to D72, section 8.1) Approved (2026-12-30).** One addition to SAV-21 is **Approved (2026-12-30), TASK-019**. Two additions, to P4 (first year lowered to the phone's year) and PHO-7 (a layout-only month is not stored), are **Approved (2027-01-02), TASK-024**. Drafted and revised 2026-12-29. One PRD for Android and iOS.
Source: [product brief](../00-overview/PROJECT-BRIEF.md) and the decisions in section 2.

## How to read the status column

| Label | Meaning |
|---|---|
| Approved (Dn) | A user decision listed in section 2 |
| Approved (Brief §n) | Marked [Confirmed] in the brief |
| Approved (Standard) | The user's standing standard for all their projects |
| Approved (Pn) | Drafter's wording or detail, accepted by the user on 2026-12-29 (P1 to P60) or 2026-12-30 (P64 to P94). All are listed in section 16 |
| Unknown | Not stated by anyone. See section 17 |

A row with two labels has a core and a detail approved from different sources.

## 1. Product

Visi ("vision" in Malay) is a native mobile app for vision board journaling: set a goal for each month, journal with notes and photos, and look back at the year in an exportable video. Store title: **Visi: Monthly Goals Journal**. Users are the owner, friends and the public. (Approved, Brief §1)

- Tagline draft: "12 goals, 12 real stories, one film". (Approved as a draft, D25)
- The product focuses on what the user did, not on manifestation. (Approved, P1)
- Platforms: Android (Google Play) and iOS (App Store), both in version 1. (Approved, D1)
- Languages: English and Bahasa Malaysia, built so more can be added. (Approved, Brief §1)
- Works offline, with no account or sign-up. (Approved, Brief §3, §6; D17)
- Age: 13 and up, with no age check. (Approved, D20)
- Everything in version 1 is free. (Approved, Brief §7)
- Launch country: Malaysia only. (Approved, D30)
- No fixed release date. (Approved, user decision 2026-12-28)

## 2. Decisions (2026-12-29 and 2026-12-30)

| ID | Decision |
|---|---|
| D1 | Both platforms are in version 1, built in tandem (Android then iOS for each build task) and launched publicly on the same day. |
| D2 | Version 1 has prompts, dated notes, drag to rearrange, pinch to crop, swipe between months and one large Add button. Carry-over of goals and Face ID or fingerprint lock are later. |
| D3 | Earlier months can be filled in, optionally, with no streaks or guilt. Empty months are skipped in the video. |
| D4 | Cloud backup is off until turned on, then automatic, with restore on a new phone. |
| D5 | Fixed eight categories, optional. Goals without one show as "No category" in the summary. |
| D6 | The goal card is always centred and cannot be moved. |
| D7 | Empty photo slots show theme colours, original category artwork and a "+". "+" never appears in videos. |
| D8 | One set of up to 9 photos per month. Inspiration photos are user-picked and count in it (keep, swap or delete). Camera or library. The user picks which show in single and 2x2. The video shows all of them. |
| D9 | No starting month: setup opens on the current month. |
| D10 | Future months: goal, category and photos can be set. Notes and result open when the month starts. |
| D11 | Result can be set during or after the month. Goal, category, result, notes and photos are always editable and deletable. |
| D12 | Highlight line is chosen at export (pick a note or type a line); otherwise there is none. |
| D13 | "Message to yourself" is chosen at export, off by default, full video only. |
| D14 | Full video: 1 to 2 minutes with goals, photos, highlight lines, category summary and optional results. Short video: a trimmed copy of about 30 seconds with goals and photos, no notes, results hidden by default. |
| D15 | Recap is available at any time with the months there are; preview before saving; "Not yet" shown gently; results can be hidden in either video. |
| D16 | The recap optionally sets any of next year's 12 months. The app moves to the new year on 1 January and keeps old years. |
| D17 | Crash reports only, no usage analytics. No Visi account or server. |
| D18 | Android automatic cloud backup is off; phone-to-phone transfer is kept. |
| D19 | "Delete all" also asks about the cloud backup. Restore replaces current data after a warning. The manual export file works across iPhone and Android. |
| D20 | Age 13 and up; no age check. |
| D21 | One widget hide switch, off by default, hides goal and photos and keeps month and theme. |
| D22 | Unfolded foldable: photos with the centred card on one side, notes and result on the other. |
| D23 | Tablets and iPad reuse the unfolded layout; no separate tablet design. |
| D24 | Widget and foldable basics accepted (sections 11 and 12). |
| D25 | Themes Minimal, Warm, Dark; export "style" means the theme; later paid theme ideas Scrapbook, Film, Pastel, Nature (not promised); later unlock at the US$4.99 price point; tagline draft; music chosen when audio is added; shared code between the apps is decided in the technical plan. |
| D26 | If notifications are refused, everything else works; reminder settings show how to turn them on; no nagging. |
| D27 | The manual export file has no password. |
| D28 | A privacy policy on a Visi subdomain of izzatismail.dev is a hard blocker before launch. |
| D29 | Crash reports are Apple's and Google's own only. Visi includes no crash tool and sends nothing (narrows D17). |
| D30 | Launch countries: Malaysia only. |
| D31 | The iPhone's own iCloud device backup may include Visi data; the privacy policy explains it. |
| D32 | In the user's words: "the overall app use a single font, but for themes can have different fonts." |
| D33 | The short video shows a few photos per month; the full video shows all (narrows D8 for the short video). |
| D34 | Turning cloud backup off asks to keep or delete the cloud copy; keep is the default. |
| D35 | In the user's words: "for the app, support light and dark mode, but the exports can have different theme." The app and widget have one look, in light and dark, following the phone; there is no in-app setting. |
| D36 | Minimal, Warm and Dark apply to exported videos only; setup asks for no theme. Theme fonts are not used on the widget; the Android widget may use the system font if it cannot use the app font. |
| D37 | Goal text and highlight lines are limited to 80 characters. |
| D38 | The short video has up to 3 photos per month, picked automatically: the single-view photo first, then the user's order. |
| D39 | Next-year goals set from a recap fill the year after the recap's year. Existing goals are kept. It is not offered if that year has ended. |
| D40 | Results are shown by default in the full video. |
| D41 | The theme preselected for an export is always Minimal. |
| D42 | A picked note over 80 characters fills the editable highlight line with its start, cut at a whole word. The note is unchanged, and the user can edit the line before export. |
| D43 | Backups and export files also keep photo order, crops and layout choices. |
| D44 | In a video, a month with no photos shows the chosen theme's placeholder art, never "+". |
| D45 | In "Delete all", the question about the cloud backup has "Keep it" preselected. |
| D46 | Deleting a goal asks for confirmation. It removes the goal's category and result and keeps that month's notes and photos. |
| D47 | The theme names Minimal, Warm and Dark stay in English in both languages. |
| D48 | The "message to yourself" is limited to 80 characters. |
| D49 | When a goal's text is erased to empty, Save is disabled; a goal is removed only by Delete, which asks first. |
| D50 | A month with no goal has no result; "Set result" is offered only when the month has a goal. |
| D51 | A month cannot have a category without a goal; a category is saved only together with a goal. |
| D52 | A note is limited to 500 characters. |
| D53 | If the cloud copy is gone, or the phone uses a different iCloud or Google account, backup pauses and asks. |
| D54 | When Visi makes an export file or a cloud backup, a damaged or missing photo is never left out silently (BAK-32, BAK-33). |
| D55 | On Android a reminder may arrive up to about an hour late, or later in battery saver. |
| D56 | If a photo chosen for a video is damaged or missing, Visi names it and never leaves it out silently. |
| D57 | Version 1 lets the user save one month, for example only January, as a picture with what the full video shows for it: photos, goal, result and highlight line. |
| D58 | The picture has one highlight line, as in the video: a picked note, a typed line or none. It does not list all notes. |
| D59 | The month is saved as one picture containing all the chosen photos. |
| D60 | The user chooses vertical or square when saving. |
| D61 | The result is shown by default and can be hidden. |
| D62 | The user starts saving from a button on the month's screen. |
| D63 | The month picture shows the year. |
| D64 | All of the month's photos go in the picture at the start, and the user can leave some out. |
| D65 | Vertical is preselected when saving. |
| D66 | The picture can use Minimal, Warm or Dark, with Minimal preselected. |
| D67 | A month that has not started cannot be saved as a picture, as in the video. |
| D68 | The picture is saved to the phone's photos and can be shared. |
| D69 | The app does not remember the choices made for a picture. |
| D70 | The picture has no message to yourself, category summary or other notes. A month with no photos shows the theme's placeholder art, and a completely empty month cannot be saved. The user sees a preview before saving. It works offline, is free and carries no location data. One month is saved at a time, and the widget has no save button. |
| D71 | The whole goal and highlight line are always shown on the month picture, never cut; the photos get smaller. If the design cannot fit this, it goes back to the user. |
| D72 | Month pictures stay free for good. |

### Where decisions replace earlier statements

| Earlier statement | Now |
|---|---|
| Project notes: "Android first, then iOS" | D1: both in version 1, built in tandem, same launch day |
| Brief §3 step 1: pick a starting month and theme | D9, D36: neither is asked; setup opens on the current month |
| Brief §2 [Proposed]: small movable card for single and 2x2 | D6: always centred |
| Brief §2 [Proposed]: carry an unfinished goal; app lock | D2: later |
| Brief §8 [Proposed]: hide widget content when the privacy lock is on | D21: a separate hide switch |
| Brief §12 open questions 1 to 3 | D25 (music, shared code), D3 (mid-year start) |
| D17: crash reports sent by Visi | D29: Visi sends nothing |
| D8: the video shows all photos | D33: the full video does; the short video shows a few per month |
| Earlier SET-2: setup asks for a theme | D36: setup asks for no theme |
| P3, earlier SET-7: the theme changes in settings and applies to the app and widget | D35, D36: no theme setting; themes apply to exported videos only |
| Brief §8, earlier WID-1: the widget follows the chosen theme | D35: the widget follows the phone's light or dark setting |
| Brief §2, D7: empty slots use theme colours | D35, D36: empty slots in the app and widget use the app's light or dark colours |
| D21, earlier WID-5: the hidden widget keeps month and theme | D35, D36: it keeps the month, in the app's light or dark look |
| P26: the widget reflects edits to the month or theme | D36: there is no theme to change; it reflects edits to the month |
| P57: theme fonts on the goal card and video | D36: in exported videos only |
| P22: the export file holds goals, categories, notes, photos, results and settings | D43: also photo order, crops and layout choices |
| P5, earlier MON-9: confirm before deleting a note or photo | D46: also before deleting a goal |
| P27, GEN-1: all text is in English and Bahasa Malaysia | D47: except the theme names, which stay in English |
| D11, MON-7: the result can be set during or after the month | D50: only when the month has a goal |
| D4, BAK-2: once turned on, cloud backup is automatic | D53, D54: it can pause and ask, or stop until a damaged or missing photo is removed |
| D34, BAK-14, BAK-28: turning backup off asks to keep or delete the copy | D53: not when the copy is gone or the account is different |
| D36, THM-1: themes apply to exported videos only | D66: also to saved month pictures |

Where this PRD and the brief differ, this PRD's approved decisions win. Brief items marked [Proposed] that are not carried into this PRD are not requirements. (Approved, P33)

## 3. Setup (onboarding)

**Story:** As a new user, I want to get to my first month quickly, without signing up.

| ID | Acceptance criterion | Status |
|---|---|---|
| SET-1 | Setup needs no account or sign-up. A first-time user can complete it in under 2 minutes. | Approved (Brief §3) |
| SET-2 | Setup asks for neither a theme nor a starting month, and works on the current month. | Approved (D9); no theme is Approved (D36) |
| SET-3 | The user can set this month's goal and category; other months can wait. | Approved (Brief §3) |
| SET-4 | The user can add inspiration photos or keep placeholders. | Approved (Brief §3, D8) |
| SET-5 | Setup asks to allow notifications. Refusing does not block setup. | Approved (Brief §3, D26) |
| SET-6 | The goal and category steps can be skipped. | Approved (P2) |
| SET-7 | Withdrawn: there is no theme setting. See THM-7. | Approved (D35, D36) |

## 4. Months and goals

**Story:** As a user, I want one main goal for each month and to move easily between months.

| ID | Acceptance criterion | Status |
|---|---|---|
| MON-1 | A year runs January to December. Each month has at most one main goal. | Approved (Brief §1, §2) |
| MON-2 | Category is optional and one of: Health, Career, Money, Family, Learning, Travel, Personal, Other. | Approved (D5) |
| MON-3 | Month and goal sit in a card that is always centred over the photos and cannot be moved. | Approved (D6) |
| MON-4 | The user can swipe between months; there is one large Add button. | Approved (D2) |
| MON-5 | Earlier months of the current year can be filled in at any time. There is no streak, no missed-month score or count, and no message about unfilled months. | Approved (D3, D9); "current year" is Approved (P4) |
| MON-6 | For a future month the user can set goal, category and photos; notes and result are unavailable until it starts. | Approved (D10) |
| MON-7 | Result is Achieved, Partly or Not yet, and can be set during or after the month. A month with no goal has no result; "Set result" is offered only when the month has a goal. | Approved (Brief §2, D11); the goal condition is Approved (D50) |
| MON-8 | Goal, category, result, notes and photos can always be edited and deleted. | Approved (D11) |
| MON-9 | Deleting a goal, note or photo asks for confirmation. Deleting a goal removes its category and result and keeps that month's notes and photos. | Approved (P5); goals are Approved (D46) |
| MON-10 | The app moves to the new year on 1 January; earlier years stay viewable. | Approved (D16) |
| MON-11 | Every month of any stored year can be filled in, edited and deleted, as in MON-8; future months still follow MON-6. | Approved (P34), reading of D11 |
| MON-12 | Goal text is limited to 80 characters, wherever it is entered. Both apps count characters the same way, so a goal accepted on one platform is accepted and restores on the other. | Approved (D37) |
| MON-13 | When a goal's text is erased to empty, Save is disabled. A goal is removed only by Delete, which asks first (MON-9). | Approved (D49) |
| MON-14 | A month cannot have a category without a goal: a category is saved only together with a goal, including in setup and on the Goal screen. | Approved (D51) |

**Addition to P4, Approved (2027-01-02), TASK-024:** when the app opens or returns and the phone's year is before the stored first year, the first year is lowered to the phone's year. Nothing is done when the phone's year is before 2000, or when the data cannot be loaded. The first year stays within 2000 to 2200, is never made invalid for a saved month, and no saved month is lost.

## 5. Notes

**Story:** As a user, I want to jot down how the month is going, with a little help if I am stuck.

| ID | Acceptance criterion | Status |
|---|---|---|
| NOTE-1 | Dated notes can be added at any time once the month has started. | Approved (D2, D10) |
| NOTE-2 | Optional prompts are offered. A note can be written without using one. | Approved (D2) |
| NOTE-3 | The starting prompts are "What went well?" and "What got in the way?", in both languages. | Approved (P6) |
| NOTE-4 | In the current month a note's date defaults to today; in an earlier month the user picks a date within that month. A note's date always falls inside its month. Notes are listed by date. | Approved (P7) |
| NOTE-5 | A note is limited to 500 characters, with a counter near the limit. Both apps count the same way, so a note accepted on one platform restores on the other. A blank note cannot be saved. | Approved (D52); the counter, counting and blank-note details are Approved (2026-12-30) |

## 6. Photos

**Story:** As a user, I want my month to look like a vision board, even before I have many photos.

| ID | Acceptance criterion | Status |
|---|---|---|
| PHO-1 | A month holds at most 9 photos, inspiration photos included; the app does not accept a tenth. | Approved (Brief §2, D8) |
| PHO-2 | Photos come from the camera or photo library. Inspiration photos are picked by the user and can be kept, swapped or deleted. | Approved (D8) |
| PHO-3 | The month shows as single, 2x2 or 3x3. In 3x3 the centre is the month and goal card with 8 photos around it. | Approved (Brief §2) |
| PHO-4 | The user picks which photos show in single and 2x2. | Approved (D8) |
| PHO-5 | The user can drag to rearrange and pinch to crop. | Approved (D2) |
| PHO-6 | Empty or partly filled layouts show the app's colours (light or dark), original category artwork and a "+" in empty slots, never blank space. | Approved (Brief §2, D7); app colours are Approved (D35, D36) |
| PHO-7 | The chosen layout is remembered for each month. | Approved (P8) |
| PHO-8 | A photo added to Visi stays in Visi if it is later removed from the phone's library. | Approved (P9) |
| PHO-9 | The library is reached through the system photo picker, without asking for access to the whole library. Camera access is requested only when needed; if refused, the rest of the app still works. | Approved (P10) |
| PHO-10 | A goal without a category, and a month without a goal, still have placeholder artwork. | Approved (P11) |
| PHO-11 | Location metadata is removed from each photo when it is added, so stored copies, backups and export files carry none. The original in the phone's library is not changed. | Approved (P35) |
| PHO-12 | With 9 photos in 3x3, the user picks the 8 around the card; the ninth is kept and appears in the full video. | Approved (P36) |

**Addition to PHO-7, Approved (2027-01-02), TASK-024:** a month with only a chosen layout is not stored. The layout is remembered once the month has a goal, photo or note.

## 7. Reminders

**Story:** As a user, I want a gentle nudge to check on my goal.

| ID | Acceptance criterion | Status |
|---|---|---|
| REM-1 | Mid-month reminder on the 15th: "How's your goal going?" | Approved (Brief §4) |
| REM-2 | Month-end reminder on the last day of the month (28th, 29th, 30th or 31st as applicable): "What did you achieve this month?" | Approved (Brief §4, §11) |
| REM-3 | Default time is 8pm; the user can change it, and can turn the mid-month or month-end reminder off. On Android a reminder may arrive up to about an hour late, or later in battery saver, so it can arrive after midnight, on the day after the date in REM-1, REM-2 or REM-4. It is still about, and opens, the month it was planned for. | Approved (Brief §4); the Android lateness is Approved (D55) |
| REM-4 | If no goal is set, one nudge is sent on the 1st. | Approved (Brief §4) |
| REM-5 | Tapping a reminder opens that month's entry. | Approved (Brief §4) |
| REM-6 | If notifications are refused, everything else works, reminder settings show how to turn them on, and the app does not nag. | Approved (D26) |
| REM-7 | A month with no goal gets only the nudge on the 1st, not the mid-month or month-end reminder. | Approved (P12) |
| REM-8 | Reminder times follow the phone's local time, and reminders work offline. | Approved (P13) |
| REM-9 | The nudge on the 1st can also be turned off. | Approved (P37) |

## 8. Year-end recap and video export

**Story:** As a user, I want to turn my year into a video I can keep or share.

| ID | Acceptance criterion | Status |
|---|---|---|
| REC-1 | Recap can be made at any time using the months that exist. Empty months are skipped. | Approved (D3, D15) |
| REC-2 | Full video order: intro with title and year; each month (goal, result, photos, highlight line); summary of results by category; optional message to yourself. | Approved (Brief §5, D12, D13) |
| REC-3 | Full video lasts 1 to 2 minutes and shows all of each month's photos. | Approved (D8, D14, D33) |
| REC-4 | Short video lasts about 30 seconds, is a trimmed version of the full one, has goals and up to 3 photos per month, no notes or message, and hides results by default. The photos are picked automatically from those not hidden: the single-view photo first, then the user's order. | Approved (D13, D14, D33); the 3-photo limit and picking are Approved (D38) |
| REC-5 | Before export the user can hide any month or photo, choose highlight lines or leave them out (the only place a note appears), pick a theme (Minimal is always preselected), choose vertical or square, and hide results in either video. Results are shown by default in the full video. | Approved (Brief §5, D12, D15, D25); how hiding notes works is Approved (P38); the full video default is Approved (D40); the preselected theme is Approved (D41) |
| REC-6 | The highlight line is a picked note or a typed line; if neither, the month has none. A highlight line is at most 80 characters. A longer picked note fills the editable highlight line with its start, cut at a whole word; the note is unchanged, and the user can edit the line before export. | Approved (D12); the limit and cut are Approved (D37, D42) |
| REC-7 | The message to yourself is off by default, chosen at export and appears only in the full video. It is at most 80 characters, counted as in MON-12. | Approved (D13); the limit is Approved (D48) |
| REC-8 | Goals without a category appear as "No category" in the summary. | Approved (D5) |
| REC-9 | "Not yet" is worded gently: it is never shown as "failed" or "missed", and has no cross mark or warning colour. | Approved (D15) for gentle wording; the test is Approved (P39) |
| REC-10 | The user previews the video before saving it. | Approved (D15) |
| REC-11 | Videos have no audio, use gentle transitions and steady timing, and never show "+". | Approved (Brief §5, D7) |
| REC-12 | Export is free and works offline. | Approved (Brief §5, §6, §7) |
| REC-13 | From the recap the user can optionally set goals for any of the 12 months of the year after the recap's year. Months that already have a goal show it, and it changes only if the user edits it. This is not offered if that year has ended. | Approved (D16); which year, keeping goals and the ended-year rule are Approved (D39) |
| REC-14 | Next-year setup covers goal and category. | Approved (P14) |
| REC-15 | A month counts as empty when it has no goal, photo, note or result. | Approved (P15) |
| REC-16 | Months that have not started are left out of the video. | Approved (P16) |
| REC-17 | If there is no month to show, the app says so and does not make a video. | Approved (P17) |
| REC-18 | The video can be saved to the phone and sent through the system share sheet. Cancelling or failing an export leaves data unchanged and lets the user retry. | Approved (P18) |
| REC-19 | If results are hidden, the summary shows the number of goals per category only. | Approved (P19) |
| REC-20 | Video length targets apply to a full year; with fewer months the video is shorter. | Approved (P20) |
| REC-21 | The full video shows a month's photos several to a screen where needed to meet REC-3, and each photo screen stays for at least 2 seconds. | Approved (P40) |
| REC-22 | The short video has no highlight lines and no category summary. | Approved (P41) |
| REC-23 | A recap can be made for any stored year, not only the current one. | Approved (P42) |
| REC-24 | In a video, a month with no photos shows the chosen theme's placeholder art, never "+". | Approved (D44) |
| REC-25 | If a photo chosen for a video is damaged or missing, the preview or export stops and names the month and photo. The user can leave that photo out of the video, or remove it from the month, and try again. | Approved (D56) |

### 8.1 Save this month (amendment 4)

**Story:** As a user, I want to keep or share a single month, for example only January, as a picture.

| ID | Acceptance criterion | Status |
|---|---|---|
| SAV-1 | The user can save one month at a time as one still picture. | Approved (D57) |
| SAV-2 | The action starts on the Month screen, for the month shown. A month of an earlier year is reached through the Year screen first. | Approved (D62) |
| SAV-3 | The picture shows what the full video shows for that month: the month, goal, result, photos and highlight line. It has no other notes, category summary or message to yourself. | Approved (D57, D58, D70) |
| SAV-4 | The picture also shows the year, which a video gives in its intro. | Approved (D63) |
| SAV-5 | The highlight line is a picked note, a typed line or none; none is the starting choice. It is at most 80 characters, and a longer picked note is cut as in REC-6. The note is unchanged, and the user can edit the shortened line. | Approved (D58); the starting choice is Approved (P80); the cut and editing are Approved (P64) |
| SAV-6 | All chosen photos are in the one picture; it is never split into several. | Approved (D59) |
| SAV-7 | All of the month's photos, up to 9, are chosen at the start. The user can leave any out of the picture; the month is unchanged. The user's photo order and crops are used. | Approved (D64); order and crops are Approved (P65) |
| SAV-8 | The user chooses vertical or square when saving. Vertical is preselected. The picture is at least 1080 x 1920 pixels vertical and 1080 x 1080 square; the technical plan sets the exact size and file type. | Approved (D60, D65); the minimum size is Approved (P88) |
| SAV-9 | The result is shown by default and can be hidden. A month with no result shows none. "Not yet" follows REC-9. | Approved (D61); the no-result and "Not yet" rules are Approved (P67) |
| SAV-10 | The user picks Minimal, Warm or Dark, with Minimal always preselected. The picture uses the theme's colours and fonts whether the phone is in light or dark, and passes the check in THM-4. | Approved (D66); theme fonts and the unlocked check are Approved (P68) |
| SAV-11 | With no photos chosen, the picture shows the theme's placeholder art. With no goal, the card shows the month name only, with no result or "no goal" text. "+" never appears. | Placeholder art is Approved (D70); no "+" and the month-name-only card are Approved (P81) |
| SAV-12 | If a chosen photo is damaged or missing, the preview, save or share stops and names the month and every such photo at once. The user can leave them out of the picture, or remove them from the month, and try again. | Approved (P82) |
| SAV-13 | A month that has not started cannot be saved as a picture, even if it has a goal or photos. The button stays, and tapping it explains why. If the month is also empty, the not-started message is shown. | Approved (D67); the button and message rules are Approved (P90) |
| SAV-14 | For an empty month (REC-15), the app says so and makes no picture. The button stays, and tapping it explains why. | Approved (D70); the button rule is Approved (P90) |
| SAV-15 | The user previews the picture before saving or sharing it. | Preview before saving is Approved (D70); before sharing is Approved (P83) |
| SAV-16 | The picture can be saved to the phone's photos and sent through the system share sheet. Cancelling or failing leaves data unchanged and lets the user retry. If the phone needs permission to save and it is refused, the app says so and sharing still works. If saving fails, the app says so and leaves no partial picture; it never reports success before the picture is saved. On iPhone, Visi asks only for permission to add pictures, and only when the user taps Save. On Android it asks for no storage or photo permission. Visi never asks to read the photo library for this. | Approved (D68); cancel, failure and refused permission are Approved (P74); the permission rules are Approved (P85) |
| SAV-17 | Saving a picture is free and works offline. Visi sends nothing. The picture file carries no location, device or capture-time metadata and nothing from the original photos. Its file name, and any title or text passed to the share sheet, contain no goal, note or highlight text. Under THM-2, saving month pictures stays free after version 1. | Offline, free and no location data are Approved (D70); free for good is Approved (D72); sending nothing is Approved (P84); the other metadata, file name and share text rules are Approved (P86) |
| SAV-18 | The choices made for a picture (line, photos left out, shape, theme, result) are not remembered. Visi keeps no lasting copy. A temporary file made for saving or sharing stays in the app's private storage, is never in a backup or export file, and is deleted when no longer needed, at the latest at the next app start. "Delete all" removes it too (BAK-22). | Approved (D69); the temporary file rule is Approved (P87) |
| SAV-19 | The screens and any text in the picture are available in English and Bahasa Malaysia (theme names as in GEN-1). The action works at the largest text size and with TalkBack and VoiceOver. Text inside the picture does not follow the phone's text size, and the preview has a spoken description. | Approved (P91) |
| SAV-20 | The new screens follow the layout rules LAY-2 to LAY-9. The picture's shape does not depend on the screen. The widget has no save action. | No widget save button is Approved (D70); the layout and shape rules are Approved (P92) |
| SAV-21 | In both shapes, with 1 to 9 photos, the whole goal and the whole highlight line (up to 80 characters each) are shown, never cut with "…". Every chosen photo is shown, and no text or photo overlaps another. The text is readable when the picture fills a phone screen; the design sets the smallest text size. The design is checked with 9 photos, an 80-character goal and line, a result and the year, in square, in both languages. If the design cannot meet this, it goes back to the user; the photo limit is not changed quietly. **Approved (2026-12-30), TASK-019**: only when rare, very wide characters do not fit at the design's smallest size, the text may shrink further, to 12 on the 540-wide design frame, which is harder to read. If it still does not fit, no picture is made and the app says the text is too wide. | Showing the whole goal and line with smaller photos, and going back to the user, are Approved (D71); every chosen photo is Approved (D59); the overlap, readability, check and photo limit details are Approved (P89); the rare-character rule was decided by the user (2026-12-30), its text is Approved (2026-12-30), TASK-019 |

With amendment 4, approved on 2026-12-30, these rows change.

| Row | Change | Status |
|---|---|---|
| D36 | Themes apply to exported videos and saved month pictures | Approved (D66) |
| THM-1, THM-3, THM-7 | Themes apply to saved month pictures as well as exported videos; the app and widget look is unchanged | Approved (D66) |
| THM-4 | The "is this unlocked?" check also covers month pictures | Approved (P68) |
| REC-5 | "The only place a note appears" means in the video; a month picture can also show a note as its highlight line | Approved (P94) |
| GEN-1 | Text in month pictures is also in both languages | Approved (P91) |
| GEN-5 | Saving a month picture joins the listed actions | Approved (P91) |
| GEN-9 | Month pictures may use theme fonts, as videos do | Approved (P68) |
| LAY-8 | The month picture preview is also checked folded and unfolded | Approved (P92) |
| LAY-10 | Month pictures, like videos, are vertical or square whatever the screen | Approved (D60); "whatever the screen" is Approved (P92) |
| BAK-23 | "Delete all" also does not remove month pictures already saved or shared, and says so | Approved (P93) |

The design and technical plan do not cover this yet; both need an update after approval.

## 9. Backup, restore and deletion

**Story:** As a user, I want my year to be safe if I lose or change phones, and to be able to erase it.

| ID | Acceptance criterion | Status |
|---|---|---|
| BAK-1 | All features except cloud backup work with no network; data is stored on the phone. | Approved (Brief §6) |
| BAK-2 | Visi's cloud backup (iCloud on iPhone, Google Drive on Android) is free and off until the user turns it on; then it is automatic and can restore on a new phone. | Approved (Brief §6, D4) |
| BAK-3 | Android's own automatic cloud backup does not copy Visi data; phone-to-phone transfer still does. | Approved (D18) |
| BAK-4 | After the first few photos the app suggests turning on backup, with a message the user can dismiss that blocks nothing. | Approved (Brief §6) |
| BAK-5 | "First few" means 3 photos, and the suggestion appears once. | Approved (P21) |
| BAK-6 | The user can make a manual export file, and a file made on either platform restores on the other. | Approved (Brief §6, D19) |
| BAK-7 | The export file holds goals, categories, notes, photos, results, settings, photo order, crops and layout choices. There is no theme or light/dark setting to include. | Approved (P22); order, crops, layouts and no theme setting are Approved (D35, D36, D43) |
| BAK-8 | The export file has no password. | Approved (D27) |
| BAK-9 | Before exporting, the app says that anyone with the file can read the notes and see the photos in it. | Approved (P23) |
| BAK-10 | Restore warns first, then replaces current data. | Approved (D19) |
| BAK-11 | A restore that fails or is given an unreadable file leaves current data unchanged. | Approved (P24) |
| BAK-12 | "Delete all" also asks whether to delete the cloud backup, with "Keep it" preselected. If this phone knows of no cloud backup, it does not ask, and says that a copy made on another phone or before a reinstall is not deleted. | Approved (D19); the preselection is Approved (D45); the second sentence is Approved (2026-12-30) |
| BAK-13 | "Delete all" asks for confirmation before anything is removed. | Approved (P25) |
| BAK-14 | Turning cloud backup off asks whether to keep or delete the cloud copy; keep is the default. | Approved (D34) |
| BAK-15 | The iPhone's own iCloud device backup may include Visi data, even when Visi's cloud backup is off. | Approved (D31) |
| BAK-16 | "Delete all" turns Visi's automatic cloud backup off. | Approved (P43) |
| BAK-17 | If turning on backup finds an existing cloud backup, the app asks to restore it or replace it, and uploads nothing until the user chooses. | Approved (P44) |
| BAK-18 | An app with no user data never overwrites a cloud backup without asking. | Approved (P45) |
| BAK-19 | Cloud backup is not sync: data from two phones is never merged. If a phone finds that another phone wrote the cloud copy last, it pauses uploading and asks whether to restore that copy or replace it. | Approved (P46) |
| BAK-20 | Before replacing any data, an import or cloud restore is checked. A damaged, too large, newer-version or rule-breaking backup (for example, two goals in a month, more than 9 photos, a goal over 80 characters or a note over 500 characters) is rejected with a message, and current data is unchanged. | Approved (P47); the goal length example is Approved (D37); the note length example is Approved (D52) |
| BAK-21 | A restore never writes outside the app's own storage. | Approved (P48) |
| BAK-22 | "Delete all" removes goals, notes, photos, results, settings, scheduled reminders, widget content and the app's temporary files. | Approved (P49) |
| BAK-23 | "Delete all" does not remove videos or export files already saved or shared outside the app, and says so. On iPhone it also says that an existing iCloud device backup may still hold Visi data, and that this is managed in iPhone settings. | Approved (P50) |
| BAK-24 | If deleting the cloud backup fails, the app says so and offers a retry; it never reports success. | Approved (P51) |
| BAK-25 | Cloud backup holds the same content as the export file (BAK-7), including photo order, crops and layout choices. | Approved (P52); order, crops and layouts are Approved (D43) |
| BAK-26 | Backup settings show when the last backup succeeded and whether the latest attempt failed. | Approved (P53) |
| BAK-27 | Before backup is turned on, the app states where the copy will be stored. | Approved (P54) |
| BAK-28 | On Android the user can disconnect Google Drive in the app: backup turns off and Visi's access is withdrawn, after the keep-or-delete choice in BAK-14. | Approved (P55) |
| BAK-29 | A restore never turns cloud backup on and never turns the widget hide switch off. If cloud backup is on, the restore warning says the cloud copy will be replaced too. | Approved (P60) |
| BAK-30 | While cloud backup is on, if the cloud copy this phone knew about is gone, backup pauses, uploads nothing, and asks: "Back up again" or "Turn off". "Turn off" does not ask the keep-or-delete question in BAK-14, because there is no copy. A copy deleted through Visi on this phone does not count as gone. | Approved (D53) |
| BAK-31 | While cloud backup is on, if the phone's iCloud or Google account differs from the one used for backup, backup pauses, uploads nothing, and asks: "Use this account" or "Turn off". Either choice leaves the copy in the earlier account unchanged, and the app says so. "Turn off" does not ask the keep-or-delete question in BAK-14. If the new account already holds a copy, "Use this account" leads to the question in BAK-17. | Approved (D53) |
| BAK-32 | If a stored photo is damaged or missing, a manual export stops, makes no file, and names the month and photo. The user can remove the photo and try again. | Approved (D54) |
| BAK-33 | If a stored photo is damaged or missing, cloud backup continues if the cloud already holds that photo. Otherwise no new backup is made until the photo is removed, and the app names the month and photo. | Approved (D54) |
| BAK-34 | If another phone saved the cloud copy last, or is uploading one, deleting the cloud copy asks again first: "Keep it" (preselected) or "Delete it anyway". | Approved (2026-12-30) |

Turning on Google Drive backup asks the user for permission to use their Google account. No Visi account exists. (Approved, D17)

Note for the technical plan: the Android project still has `android:allowBackup="true"`, and its backup rule files are unedited samples (checked 2026-12-29). To meet BAK-3, the cloud-backup and phone-transfer rules need separate handling and testing.

## 10. Themes and later purchase

| ID | Acceptance criterion | Status |
|---|---|---|
| THM-1 | Version 1 has Minimal, Warm and Dark, all free. They apply to exported videos only, and the export style is the theme. | Approved (D25); exports only is Approved (D36) |
| THM-2 | Anything free in version 1 stays free, including its themes and the silent full recap. No "all features free forever" promise. | Approved (Brief §7) |
| THM-3 | Themes are data (colours, fonts, goal card, placeholder art, video style) defined in files shared by both apps. They define the look of exported videos only. | Approved (Brief §7); exports only is Approved (D36) |
| THM-4 | Every theme and video style passes one "is this unlocked?" check, which always says yes in version 1. | Approved (Brief §7) |
| THM-5 | Video export allows a music track to be added later without a rewrite. | Approved (Brief §7) |
| THM-6 | Version 1 contains no billing code or in-app purchase. | Approved (Brief §7) |
| THM-7 | The app and widget have one look, in light and dark. It follows the phone's setting; there is no in-app light, dark or theme setting. The look changes when the phone's setting changes, without restarting the app. The theme picked for an export does not change it. | Approved (D35, D36) |

## 11. Home screen widget

**Story:** As a user, I want to see this month's goal on my home screen, and hide it when I do not want others to.

| ID | Acceptance criterion | Status |
|---|---|---|
| WID-1 | Widgets exist on both platforms in small and medium sizes, free, in the app's look, light or dark following the phone. | Approved (Brief §8, D24); the look is Approved (D35) |
| WID-2 | It shows the month, goal and one photo (the single-view pick) or a placeholder; with no goal it asks for one. | Approved (D24) |
| WID-3 | Tapping it opens that month. | Approved (D24) |
| WID-4 | It works offline and updates when the month changes. | Approved (D24) |
| WID-5 | A hide switch, off by default, hides goal and photos and keeps the month. | Approved (D21); no theme is Approved (D36) |
| WID-6 | Edits to the month show on the widget. | Approved (P26); narrowed, Approved (D36) |

## 12. Foldables, tablets and screen layouts

**Story:** As a user of a foldable or tablet, I want the app to use the space without losing my place.

| ID | Acceptance criterion | Status |
|---|---|---|
| LAY-1 | Version 1 supports iPhone Duo and Android foldables, including Galaxy Z Fold8 and Fold8 Ultra shapes. | Approved (Brief, Foldable support) |
| LAY-2 | Layout follows the available window space, not device model; folded behaves as a normal phone. | Approved (D24) |
| LAY-3 | Unfolded: photos with the centred goal card on one side, notes and result on the other. | Approved (D22) |
| LAY-4 | Nothing important sits on the fold or hinge. | Approved (D24) |
| LAY-5 | Folding or unfolding keeps the month, draft note and scroll position. | Approved (D24) |
| LAY-6 | Split screen and both orientations work, with one column when too narrow. | Approved (D24) |
| LAY-7 | Fold8: card and buttons fit the short, wide cover. Fold8 Ultra: two panes are not cramped on the nearly square inner screen and grid photos are cropped suitably. | Approved (D24) |
| LAY-8 | Setup, recap preview and widget are checked folded and unfolded. | Approved (D24) |
| LAY-9 | Tablets and iPad reuse the unfolded layout. | Approved (D23) |
| LAY-10 | Videos are vertical or square whatever the screen. | Approved (D24) |
| LAY-11 | Testing uses simulators or emulators, and real devices where available. | Approved (D24) |

## 13. Cross-cutting requirements

| ID | Acceptance criterion | Status |
|---|---|---|
| GEN-1 | All app text, reminders, widget text and video text is available in English and Bahasa Malaysia. The theme names Minimal, Warm and Dark stay in English in both. | Approved (Brief §1) for both languages; coverage list is Approved (P27); theme names are Approved (D47) |
| GEN-2 | The app follows the phone's language and falls back to English. | Approved (P28) |
| GEN-3 | Android and iOS have the same screens, flows, wording and states, differing only where the operating system owns the behaviour, or where this PRD says so; other differences are listed in DESIGN.md. | Approved (Standard) |
| GEN-4 | The system text-size setting works: at the largest setting, all text can be read and all controls can be reached. | Approved (Standard) for the setting; the test is Approved (P56) |
| GEN-5 | Setting a goal, adding a note or photo, setting a result, exporting, backup and "Delete all" can each be completed with TalkBack and VoiceOver. | Approved (P29) |
| GEN-6 | Photos are compressed to limit storage and backup size (up to 108 a year). Each stored photo keeps at least 1920 pixels on its long edge, or its original size if smaller. | Approved (P30) |
| GEN-7 | Artwork and fonts are original or licensed for this use. | Approved (D7 for placeholder artwork; Standard for fonts) |
| GEN-8 | The app's interface uses one font. The widget does not use theme fonts; the Android widget may use the system font if it cannot use the app font. | Approved (D32); the widget rules are Approved (D36) |
| GEN-9 | Exported videos, including their goal card, may use the theme's own fonts. | Approved (P57), reading of D32; exports only is Approved (D36) |

Theme fonts need an ADR approved by the user before design is approved.

## 14. Privacy and data

| ID | Acceptance criterion | Status |
|---|---|---|
| PRI-1 | No Visi account or server; no usage analytics. | Approved (D17) |
| PRI-2 | Visi sends nothing to the developer or any third party and includes no crash tool. Crash reports are only those Apple and Google collect themselves. Cloud backup goes to the user's own iCloud or Google Drive when turned on. | Approved (D4, D29) |
| PRI-3 | The app puts no goals, notes or photos into logs or crash messages. | Approved (P31) |
| PRI-4 | A privacy policy covers Apple's and Google's crash reports, cloud backup and the iPhone's iCloud device backup. | Approved (D28, D29, D31) |
| PRI-5 | The privacy policy is in English and Bahasa Malaysia and is linked in the app and in both store listings. | Approved (P32) |

### Compliance status

A lightweight compliance check was done on 2026-12-29. It is not legal advice, and its sources were read through a summarising fetch tool. It ran before D29 and D30.

- Unconfirmed: whether Malaysia's Personal Data Protection Act (PDPA) applies to this free app. Approved: design as if it does (P58).
- Unconfirmed: what the PDPA rules on consent for under-18s require of an app open from age 13 with no age check. D29 removes the third-party crash tool that raised the point; whether it affects anything else is not confirmed.
- Not verified: PDPA commencement dates and guidelines.
- D30 limits launch to Malaysia. Adding any country needs a new age and privacy check first. (Approved, P59)

## 15. Non-goals and deferred items

**Not in version 1:** sharing inside the app with friends; more themes; recap with audio and music; one-time purchase (US$4.99 price point) and "restore purchase"; more languages; carrying a goal to the next month; Face ID or fingerprint lock. (Approved, Brief §7, §8; D2, D25)

**Not planned:** Visi accounts or server, usage analytics, a third-party crash tool, streaks, age check, separate tablet design, password on the export file. (Approved, D3, D17, D20, D23, D27, D29)

**When purchase arrives (Approved, Brief §7):** locked themes can be previewed with the user's own photos; a purchase does not carry over between iPhone and Android.

**Ideas, not promised:** paid themes Scrapbook, Film, Pastel, Nature (D25); the brief's music source suggestions, decided when audio is added.

## 16. Accepted additions

The user accepted all of these on 2026-12-29.

| ID | Proposal |
|---|---|
| P1 | Focus on what the user did, not on manifestation. |
| P2 | Goal and category can be skipped in setup. |
| P3 | Theme can be changed in settings and applies to the app and widget. (Replaced by D35, D36) |
| P4 | "Earlier months" means the current year; years before first use cannot be added. |
| P5 | Confirm before deleting a note or photo. (Extended by D46) |
| P6 | Starting prompts: "What went well?" and "What got in the way?" |
| P7 | Note date defaults to today in the current month; in an earlier month the user picks a date within it; a date always falls inside its month; notes listed by date. |
| P8 | Layout (single, 2x2, 3x3) remembered per month. |
| P9 | Photos stay in Visi if removed from the phone's library. |
| P10 | Use the system photo picker; ask for camera access only when needed; refusal leaves the rest working. |
| P11 | Placeholder art also for no category and no goal. |
| P12 | With no goal, only the nudge on the 1st. |
| P13 | Reminders use local time and work offline. |
| P14 | Next-year setup covers goal and category. |
| P15 | Empty month: no goal, photo, note or result. |
| P16 | Months not yet started are left out of the video. |
| P17 | No months to show: explain, make no video. |
| P18 | Save to phone and share sheet; cancel or failure is safe and retryable. |
| P19 | With results hidden, the summary shows goal counts per category only. |
| P20 | Length targets apply to a full year; fewer months make a shorter video. |
| P21 | Backup suggestion after 3 photos, once. |
| P22 | Export file holds goals, categories, notes, photos, results and settings. (Extended by D43) |
| P23 | Warn that anyone with the export file can read your notes and see your photos. |
| P24 | A failed restore changes nothing. |
| P25 | Confirm before "Delete all". |
| P26 | Widget reflects edits to the month or theme. (Narrowed by D36) |
| P27 | Both languages cover app text, reminders, widget and video text. (Narrowed by D47) |
| P28 | Follow the phone's language, fall back to English. |
| P29 | The listed main actions work with TalkBack and VoiceOver. |
| P30 | Compress photos, keeping at least 1920 pixels on the long edge. |
| P31 | No goals, notes or photos in logs or crash messages. |
| P32 | Privacy policy in Malay and English, linked in the app and both store listings. |
| P33 | Approved decisions win over the brief; uncarried [Proposed] brief items are not requirements. |
| P34 | All months of any stored year can be filled in, edited and deleted; future months still follow MON-6. |
| P35 | Remove location metadata from photos when added. |
| P36 | In 3x3, pick 8 of 9 photos; the ninth appears in the full video. |
| P37 | The nudge on the 1st can be turned off. |
| P38 | "Hide any note" means removing a month's highlight line. |
| P39 | "Not yet" is never "failed" or "missed", with no cross mark or warning colour. |
| P40 | Full video groups photos as needed; each photo screen lasts at least 2 seconds. |
| P41 | Short video has no highlight lines or category summary. |
| P42 | Recap for any stored year. |
| P43 | "Delete all" turns automatic cloud backup off. |
| P44 | Existing cloud backup: ask restore or replace before any upload. |
| P45 | An empty app never overwrites a cloud backup without asking. |
| P46 | No sync or merge between phones; ask before replacing another phone's copy. |
| P47 | Check imports and cloud restores before replacing data; reject bad ones. |
| P48 | A restore never writes outside app storage. |
| P49 | Scope of "Delete all". |
| P50 | Saved or shared files are not removed, and the app says so. On iPhone it also says that an existing iCloud device backup may still hold Visi data, and that this is managed in iPhone settings. |
| P51 | Failed cloud deletion is reported, with retry. |
| P52 | Cloud backup holds the same content as the export file. |
| P53 | Show last backup success and failure. |
| P54 | State the backup destination before enabling. |
| P55 | Disconnect Google Drive in the app. |
| P56 | Test for the largest text size. |
| P57 | Theme content (goal card, video) may use theme fonts. (Narrowed by D36) |
| P58 | Design as if PDPA applies. |
| P59 | A new age and privacy check before adding any country. |
| P60 | A restore never turns cloud backup on or the widget hide switch off; with backup on, the warning says the cloud copy is replaced too. |

### Added with amendment 4

The user accepted these on 2026-12-30.

Numbers from P61 that are not listed here are unused.

| ID | Proposal |
|---|---|
| P64 | A picked note over 80 characters is shortened at a whole word, and the user can edit it (SAV-5). |
| P65 | The month picture uses the user's photo order and crops (SAV-7). |
| P67 | A month with no result shows none, and "Not yet" is worded gently (SAV-9). |
| P68 | The picture may use the theme's fonts and passes the unlocked check (SAV-10). |
| P74 | Cancelling or failing a save changes nothing and can be retried; a failure is reported, leaves no partial picture and is never shown as success early; with permission refused, sharing still works (SAV-16). |
| P80 | No highlight line is the starting choice (SAV-5). |
| P81 | "+" never appears, and with no goal the card shows the month name only (SAV-11). |
| P82 | Damaged or missing photos stop the preview, save or share and are all named at once (SAV-12). |
| P83 | The preview also comes before sharing (SAV-15). |
| P84 | Visi sends nothing when a picture is saved (SAV-17). |
| P85 | iPhone asks only to add pictures, on Save; Android asks for no storage or photo permission; the library is never read for this (SAV-16). |
| P86 | No device or capture-time metadata or anything from the originals; no goal, note or highlight text in file names or share text (SAV-17). |
| P87 | Temporary picture files are private, not backed up, and deleted (SAV-18). |
| P88 | Minimum size 1080 x 1920 vertical and 1080 x 1080 square (SAV-8). |
| P89 | No overlap, readable text, a worst-case design check, and no quiet change to the photo limit (SAV-21). |
| P90 | Blocked months keep the button and explain; "not started" wins over "empty" (SAV-13, SAV-14). |
| P91 | Both languages, large text and screen readers; picture text keeps its size and the preview has a spoken description (SAV-19). |
| P92 | Foldable and tablet layout rules apply, and the picture's shape does not depend on the screen (SAV-20). |
| P93 | "Delete all" leaves saved or shared pictures and says so (BAK-23). |
| P94 | REC-5's "only place a note appears" refers to the video. |

## 17. Open questions (Unknown)

| ID | Question | Needed by |
|---|---|---|
| Q1 | What public contact email (Google Play), support URL (Apple) and contact method in the privacy policy? Do not put a personal email in this public repo. | Launch |

Q6 (who checks the Bahasa Malaysia wording) is answered: the product owner (the user) checks it (2026-12-29). Q2 (short video photos) was answered by D33, Q3 (cloud copy when backup is turned off) by D34, Q4 (turning crash reports off) no longer applies to Visi itself, which has no crash tool (D29), Q5 (light or dark) is answered by D35, Q7 (short video photos per month) by D38, Q8 (which year next-year goals fill) by D39, Q9 (preselected export theme) by D41, and Q10 (a picked note over 80 characters) by D42. Q11 to Q18 (saving a month as a picture) are answered by D62 to D69, in that order (2026-12-30).

Minimum OS versions, technology, storage and what code the two apps share are decided in the technical plan, not here.

## 18. Launch blockers

| ID | Blocker | Status |
|---|---|---|
| LB-1 | **HARD BLOCKER:** the privacy policy is live on a Visi subdomain of izzatismail.dev before launch. The contact method is Unknown (Q1). | Approved (D28) |
| LB-2 | Both platforms are ready, so they launch on the same day. | Approved (D1) |
| LB-3 | The "Visi" name is checked (App Store, Play Store, MyIPO, domain, social handles) before any store listing or branding. Not done. | Approved |
| LB-4 | Current store rules and publishing requirements are verified; the brief's notes are unchecked here. | Approved |
| LB-5 | Malaysian age and privacy rules are checked, including the unconfirmed PDPA points in section 14. | Approved |
| LB-6 | Store listings have the privacy policy link; Google Play has a public contact email; Apple has a support URL (Q1). | Approved |
| LB-7 | Google Play data safety and Apple App Privacy forms, age rating, target audience and the EU trader status declaration are completed. | Approved |
| LB-8 | Before launch, the developer accepts that Google Play shows the developer's legal name. | Approved |

The user accepted LB-3 to LB-8, with P1 to P60, on 2026-12-29. Store requirements in LB-6 to LB-8 come from the lightweight check and must be re-verified under LB-4.
