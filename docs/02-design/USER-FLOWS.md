# Visi: User Flows and Screens

**Status: Approved (2026-12-29, APR-051). Text labelled "Approved (2026-12-30), TASK-019" was approved on 2026-12-30 (APR-057).** Source: [PRD](../01-product/PRD.md), including amendment 1 and amendment 2 (D45 to D51), and section 8.1 (approved 2026-12-30). Android and iOS share these flows. IDs in brackets are PRD requirements. Wording shown is draft English; Bahasa Malaysia wording is checked by the product owner.

## 1. Flows

```
First run
  S02 Goal (Skip) -> S03 Photos (Skip) -> S04 Reminders (Not now) -> S05 Month

Daily use
  S05 Month <-swipe-> other months
   |- Add ------------> S06 Add sheet -> S09 Note | S10 Photos | S07 Goal | S08 Result
   |- tap goal card --> S07 Goal
   |- Save this month -> S23 Options   (Approved (2026-12-30), TASK-019)
   |- year title -----> S12 Year -> tap month -> S05
   |- recap ----------> S13 Recap options
   '- settings -------> S18 Settings

Recap
  S13 Options -> S14 Choose content -> S15 Preview -> S16 Export -> Save / Share
      '-> S17 Next year's goals (optional)

Save this month (Approved (2026-12-30), TASK-019)
  S05 -> not started or empty: dialog, stay on S05
  S05 -> S23 Options -tap picture-> S24 Full preview
          |- highlight line -> S25 -> (pick a note) -> S23
          |- photos --------> S26 -> S23
          '- Share / Save to phone (from S23 or S24)
               '- damaged photo, no permission, failure: message, then retry

Entry from outside
  Reminder tap -> S05 for that month (REM-5)
  Widget tap   -> S05 for that month (WID-3)
```

Back returns one step. In setup, Back keeps what was typed. Setup is done after S04 and is not shown again, except after "Delete all" (Approved).

## 2. Screens

Setup has no theme step (SET-2), so there is no S01; other IDs are unchanged.

| ID | Screen | Content and actions | States | PRD |
|---|---|---|---|---|
| S02 | Setup: this month's goal | Goal text (up to 80 characters, with a counter), optional category chips. A category is saved only together with a goal (MON-14, Approved). Continue, Skip. | empty, typing, at limit, filled | SET-2, SET-3, SET-6, MON-1, MON-2, MON-12, MON-14 |
| S03 | Setup: photos | 3x3 placeholder grid; add from camera or library. Continue, "Keep placeholders". | empty, partly filled, full (9), importing, import failed, camera refused | SET-4, PHO-1, PHO-2, PHO-6, PHO-9, PHO-11 |
| S04 | Setup: reminders | What is sent and when (15th, last day, 8pm; 1st if no goal). "Allow reminders", "Not now". | default, system prompt, refused | SET-5, REM-1 to REM-4, REM-6 |
| S05 | Month (home) | Top bar: year, recap, settings. Month with previous/next arrows and layout switch (single, 2x2, 3x3). Photo grid with centred goal card. Result chip. Notes by date. One large Add button. | see section 3 | MON-1 to MON-11, PHO-3, PHO-6, PHO-7, PHO-10, LAY-2 to LAY-6 |
| S06 | Add sheet | Note, Photos, Goal, Result. Unavailable items are explained, not hidden. Result needs a goal ("Set a goal first"). | current or past month; no goal (Result unavailable); future month (Note and Result unavailable: "Opens on 1 March") | MON-4, MON-6 |
| S07 | Goal | Goal text (up to 80 characters, with a counter), category (saved only together with a goal), Save (disabled when the text is empty), Delete goal (confirmed first; removes category and result, keeps notes and photos; amendment 2, Approved). | new, edit, empty, at limit, unsaved changes, save failed, delete confirm | MON-2, MON-6, MON-8, MON-12, MON-13, MON-14 |
| S08 | Result | Achieved, Partly, Not yet; Clear. Only for a month with a goal (D50, Approved). | none, selected | MON-7, MON-8, REC-9 |
| S09 | Note | Date, text, optional prompts ("What went well?", "What got in the way?"). Save, Delete. | new, edit, draft kept, save failed, delete confirm | NOTE-1 to NOTE-4, MON-8, MON-9 |
| S10 | Photos | All of the month's photos (up to 9). Add, swap, delete, reorder, three pickers: the single-view photo, the 4 for 2x2, and the 8 around the 3x3 card. Count "4 of 9". | empty, partly, full (Add disabled with reason), importing, import failed, not enough storage, camera refused, delete confirm | PHO-1, PHO-2, PHO-4, PHO-5, PHO-8, PHO-9, PHO-11, PHO-12, MON-9 |
| S11 | Crop | Pinch and drag one photo in its frame. Zoom buttons as the non-gesture option. Done, Cancel. | default | PHO-5 |
| S12 | Year | Year switcher; 12 month tiles with photo, goal, result. No counts, streaks or "missed" marks. The next year appears once it has at least one goal; its months are future months. | filled months, plain unfilled months, future months, only one year | MON-4, MON-5, MON-6, MON-10, MON-11, REC-13, REC-23 |
| S13 | Recap options | Year, Full or Short, video theme (Minimal always preselected), vertical or square, show results (on for Full, off for Short), "Message to yourself" (Full only, off). | default; no months: "Add a goal, photo or note first" and no video | REC-1 to REC-5, REC-7, REC-12, REC-15 to REC-17, REC-23, THM-1, THM-4 |
| S14 | Recap content | Per month: include on/off, photos on/off, highlight line (none, pick a note, type; up to 80 characters). A longer picked note fills the line with its start, cut at a whole word, still editable. A photo chooser per month to leave single photos out of this video. Message text if on (up to 80 characters, with a counter). Short video: no highlight lines; up to 3 photos per month picked automatically from those left on, with the same chooser. | default, month hidden, all hidden (cannot continue), note trimmed ("Shortened to fit. You can edit it."), message at limit | REC-4 to REC-7, REC-19, REC-22 |
| S15 | Preview | Silent playback in the chosen shape and theme. If it fails, an animation above the text plays once (still frame with reduce motion). A month with no photos shows the theme's artwork. Back to edit, Save video. | preparing, playing, paused, failed with Retry | REC-10, REC-11, REC-21, REC-24 |
| S16 | Export | An animation above the text (loops while exporting; plays once when done or failed; still frame with reduce motion). Progress with Cancel; then Save to phone, Share. | exporting, done, saved, cancelled, failed with Retry, not enough storage | REC-12, REC-18 |
| S17 | Next year's goals | 12 months of the year after the recap's year, goal and category each; all optional. Existing goals are shown and change only if edited. Erasing an existing goal here disables Save, with a hint on that month; deleting is done on the Goal screen. Months that never had a goal can stay blank. Not offered if that year has ended. | empty, partly filled, existing goal erased, saved, not offered | REC-13, REC-14, REC-16, MON-12 |
| S18 | Settings | Reminders, Backup, Export file, Restore, Hide goal on widget (off), Privacy policy, Licences (font notices), Delete all. No theme or light/dark setting. | default | THM-7, WID-5, PRI-4, PRI-5, GEN-7 |
| S19 | Reminders | Mid-month on/off, month-end on/off, 1st nudge on/off, time. | on; notifications refused: banner "Turn on in phone settings" with a button, shown here only | REM-3, REM-6, REM-9 |
| S20 | Backup | Turn on (states where the copy goes), last success, latest attempt, turn off (keep or delete, keep preselected), Disconnect Google Drive (Android; same choice). "Replace it with this phone's data" asks to confirm. | off, turning on, on, backing up, failed, no network, existing copy found (restore or replace), another phone wrote last (paused), deletion failed with Retry | BAK-2, BAK-14, BAK-17 to BAK-19, BAK-24 to BAK-28 |
| S21 | Export file and restore | Export with "anyone with the file can read your notes and see your photos"; restore with replace warning. | idle, working, done, cancelled, rejected (damaged, too large, newer version, rule-breaking), failed with data unchanged | BAK-6 to BAK-11, BAK-20, BAK-21, BAK-29 |
| S22 | Delete all | What is removed and what is not; cloud copy choice ("Keep it" first and preselected); confirm ("Are you sure?", naming the cloud copy if it is to be deleted). | confirm, deleting, done (back to S02), cloud deletion failed with Retry | BAK-12, BAK-13, BAK-16, BAK-22 to BAK-24 |
| S23 | Save this month (Approved (2026-12-30), TASK-019) | Preview; shape (Vertical preselected, Square); theme (Minimal preselected); highlight line; photos; show result (on; hidden with no result or goal); Share, Save to phone. | making, ready, saving, saved, save failed, not enough storage, picture not made with Try again, permission refused (iPhone), damaged or missing photos; text too wide to fit, Photos restricted (iPhone) (both Approved (2026-12-30), TASK-019) | SAV-1, SAV-3 to SAV-12, SAV-15 to SAV-19 |
| S24 | Full preview (Approved (2026-12-30), TASK-019) | The picture as large as fits; Share, Save to phone. | vertical, square | SAV-15, SAV-19 |
| S25 | Highlight line (Approved (2026-12-30), TASK-019) | Sheet: None (preselected), pick a note from the month, type a line; up to 80 characters; Done. | none, typed, picked, shortened, no notes (pick disabled with a reason) | SAV-5 |
| S26 | Picture photos (Approved (2026-12-30), TASK-019) | All the month's photos, on at the start; turn any off; count; Done. The month is unchanged. | all on, some off, all off (placeholder art) | SAV-7, SAV-11 |
| W1 | Widget small | Month, goal, one photo. | see section 4 | WID-1 to WID-6 |
| W2 | Widget medium | Photo beside month and goal. | see section 4 | WID-1 to WID-6 |

A one-time, dismissible backup suggestion appears on S05 after the 3rd photo (BAK-4, BAK-5).

## 3. Month screen (S05) states

| State | What shows |
|---|---|
| Loading | Card and grid outlines, no spinner unless it takes over 1 second (Approved) |
| No goal, no photos | Single layout for a new month: neutral art and "+" clear of the card; card: "What is your goal for March?". No Result row |
| Goal, no category | Neutral placeholder art (PHO-10) |
| Partly filled | Photos plus placeholder art and "+" |
| Filled | Single, 2x2 or 3x3 |
| No notes | "No notes yet" with the two prompts as shortcuts |
| Future month | Goal, category and photos editable; "Notes and result open on 1 March" (MON-6) |
| Past month | Same as current. No message about being unfilled (MON-5) |
| Photo unreadable | That slot shows the greyed landscape and "Couldn't open photo" with Remove; Result and Notes stay |
| Load failed | "Couldn't load this month" with Retry |
| Save this month (Approved (2026-12-30), TASK-019) | Button beside the layout switch. A month not started, or empty, shows a dialog explaining why (SAV-13, SAV-14) |

## 4. Widget states (W1, W2)

Light or dark follows the phone (WID-1, THM-7).

| State | What shows |
|---|---|
| Goal and photo | Month, goal, the single-view photo |
| Goal, no photo | Month, goal, placeholder art |
| No goal | Month, "Set a goal" (WID-2) |
| Hidden (switch on) | Month only (WID-5) |
| New month | Updates to the new month (WID-4) |
| Data unavailable | Month name and "Open Visi" (Approved) |

## 5. Design choices

Accepted by the user on 2026-12-29 (this is not approval of these documents):
1. A Year screen (S12) is how past years are reached; it shows next year once that year has a goal.
2. "Add" opens a sheet with Note, Photos, Goal and Result.
3. Month arrows sit beside the swipe, for accessibility.
4. Results are shown by default in the full video; a Licences row is in Settings.

Approved with this document (APR-051): the recap defaults not listed above (results hidden in the short video is REC-4), the single layout as the starting layout of a new month, and the states marked "(Approved)".
