# Product Brief: Visi: Monthly Goals Journal

Brainstorm output, 28 December 2026. Input for PRDs, designs and system architecture.

**Status labels**
- **[Confirmed]**: decided by the product owner.
- **[Proposed]**: suggested during brainstorming, not yet confirmed. Validate before treating as a requirement.

## 1. Vision

A native mobile app for vision board journaling: set a goal for each month, journal with notes and photos, and look back at the year in an exportable video. **[Confirmed]**

- Working pitch: 12 goals, 12 real stories, one film. Focus on what the user did, not on manifestation. **[Proposed]**
- App name: **Visi** ("vision" in Malay). Store title: **Visi: Monthly Goals Journal**. **[Confirmed]**
- Users: the owner, friends and the public. **[Confirmed]**
- Platforms: iOS (App Store) and Android (Google Play). **[Confirmed]**
- Languages at launch: English and Bahasa Malaysia, built so more can be added. **[Confirmed]**
- Codebase: separate native iOS and Android apps in one monorepo. **[Confirmed]**
- A year runs January to December. Past years stay viewable. **[Confirmed]**

## Foldable support (version 1) **[Confirmed]**

Version 1 must support layouts for iPhone Duo and Android foldables.

All **[Proposed]**:
- Lay out by available window size, not device model. Use size classes on iOS and Window Size Classes (Jetpack WindowManager) on Android.
- Folded: the standard phone layout.
- Unfolded: two panes, with the photo grid on one side and goal, notes and result on the other.
- Keep the goal card, faces and buttons clear of the fold or hinge.
- Folding or unfolding keeps the current month, draft note and scroll position.
- Handle split screen, both orientations, and wide as well as tall unfolded shapes.
- Check onboarding, recap preview and widgets on outer and inner displays.
- Exported videos stay vertical or square regardless of screen.
- Test on simulators and emulators, and on real devices before launch where possible.

### Two Android foldable shapes to cater for **[Confirmed]**

| Device | Cover screen | Main screen |
|---|---|---|
| Galaxy Z Fold8 (wide) | 5.5", about 10:16 | 7.6", 4:3 |
| Galaxy Z Fold8 Ultra (tall cover) | 6.5", 21:9 | 8.0", about 11:10 |

Design implications **[Proposed]**:
- Fold8: the cover is short and wide, so check the goal card and buttons fit without crowding. Unfolded suits side-by-side panes.
- Fold8 Ultra: the cover is tall and narrow. Unfolded is nearly square, so check that two panes are not too cramped and crop grid photos accordingly.
- Treat these as test targets, not hard-coded sizes.

### Design mockups (later) **[Confirmed]**
Create mockups for standard phones, iPhone Duo, Fold8 and Fold8 Ultra, folded and unfolded, covering the month screen (single, 2x2, 3x3), onboarding, recap preview and widget.

Reference checked December 2026: iPhone Duo has a 5.4-inch outer and 7.6-inch inner display (iOS 27.1).

## 2. Monthly goals and journaling

### Confirmed
- One main goal per month, with an optional category.
- Each month has notes and pictures, shown as a single photo, 2x2 grid or 3x3 grid.
- Grid photos are the background; month and goal sit in the middle of the screen.
- Up to 9 photos per month, chosen by the user. The app holds no more than that.
- Empty or partly filled grids show a placeholder look, never blank space.
- Month-end result: achieved, partly or not yet.
- In 3x3, the centre tile is the month and goal, with 8 photos visible around it.

### Proposed
- Categories: Health, Career, Money, Family, Learning, Travel, Personal, Other.
- The 9 photos include any inspiration photos. For single or 2x2, the user picks which to show.
- Layout: small movable card for single and 2x2.
- The ninth photo appears in the year-end video.
- Placeholders: theme colours and original category artwork; a "+" tile in empty slots, hidden in exports.
- Dated notes can be added at any time.
- Optional prompts, e.g. "What went well?" and "What got in the way?"
- Drag to rearrange, pinch to crop.
- Carry an unfinished goal to the next month.
- Optional Face ID or fingerprint lock.
- Past months can be filled in later. No streaks or guilt.
- Swipe between months; one large "Add" button.

## 3. Onboarding **[Confirmed]**

Under 2 minutes, no account or sign-up.
1. Pick a starting month and theme. Users can start in any month.
2. Set this month's goal and category. Other months can wait.
3. Add inspiration photos or keep placeholders.
4. Allow notifications.

## 4. Reminders **[Confirmed]**

- Mid-month (15th): "How's your goal going?"
- Month-end (last day): "What did you achieve this month?"
- Default time 8pm; user can change the time or turn either off.
- If no goal is set, one nudge on the 1st.
- Tapping a reminder opens that month's entry.

## 5. Year-end recap

**Version 1 includes both the full recap video and the shorter shareable version, without audio.** Users can add sound in Instagram or TikTok. **[Confirmed]**

### Full recap flow **[Confirmed]**
1. Intro with title and year.
2. Each month: goal, result, grid photos and one highlight line.
3. Summary of results by category.
4. A message to yourself, then an option to set next year's goals.

- Before export, the user can hide any month, photo or note, choose highlight lines, pick a style, and choose vertical or square.
- Video export is free.
- Use gentle transitions and steady timing that works with any song added later. **[Confirmed]**

### Export versions **[Proposed]**

| | Full recap | Shareable |
|---|---|---|
| Length | 1 to 2 minutes | About 30 seconds |
| Content | Goals, photos, highlights, summary | Goals and photos |
| Journal notes | Chosen highlights | None |
| Results | Optional | Hidden by default |

- The shareable version reuses the full recap with fewer screens.
- Recap available at any time with however many months exist.
- "Not yet" shown gently, with an option to hide results.
- Preview before export.

## 6. Backup **[Confirmed]**

- Works offline, data stored on the phone.
- Optional backup to the user's iCloud (iPhone) or Google Drive (Android). Free.
- Manual export file as a safety net, which could help when switching platforms.
- Gentle prompt to enable backup after the first few photos.
- No server or accounts expected in version 1. **[Proposed]**

## 7. Monetisation and themes

### Version 1 **[Confirmed]**
- Everything in version 1 is free. No in-app purchase yet.
- Anything free in version 1 stays free, including its themes and the silent full recap.
- Do not promise "all features free forever".

### Later: one-time purchase **[Confirmed]**
- A one-time unlock arrives with more themes and recap with audio. Price: **US$5**. (Likely set as the US$4.99 price point. **[Proposed]**)
- Only new themes, new styles and recap with audio are paid.
- Uses Apple and Google in-app purchase; their cut is accepted.
- "Restore purchase" button. A purchase does not carry over between iPhone and Android.
- Locked themes can be previewed with the user's own photos.

### Build for it in version 1 **[Confirmed]**
- Themes as data: colours, fonts, goal card, placeholder art and video style defined in shared files in the monorepo.
- One "is this unlocked?" check for every theme and video style. It always says yes in version 1.
- Video export designed so a music track can be added later without a rewrite.
- No billing code until there is something to sell.

Suggested version 1 themes: Minimal, Warm, Dark. Suggested later paid themes: Scrapbook, Film, Pastel, Nature. **[Proposed]**

## 8. Home screen widget (version 1) **[Confirmed]**

A home screen widget is a must for version 1, on both iOS and Android.

All **[Proposed]**:
- Shows the current month, goal and a grid photo or placeholder.
- Tapping opens that month's journal.
- Free for all users; follows the chosen theme.
- Option to hide goal and photos when the privacy lock is on.
- Works offline and updates when the month changes.

### Later, not in version 1 **[Confirmed]**
- Sharing inside the app with friends
- More themes
- Recap with audio
- One-time purchase
- More languages

## Music for the year-end video (later, not in version 1)

Version 1 videos have no audio. **[Confirmed]** Suggestions for when audio is added. All **[Proposed]**:

1. **Bundle 5 to 8 instrumental tracks** in the app, so export works offline. Keep a "no music" option.
2. **Prefer CC0 tracks** (e.g. CC0-filtered results on OpenGameArt, Freesound or itch.io). No credit needed, and bundling and redistribution are allowed. Verify each uploader's right to release the track.
3. **Pixabay Music** is a larger pool, but its Content License bars standalone redistribution. Check that bundling in an app is acceptable.
4. **AI-generated option:** generate tracks once during development, not inside the app. Stable Audio and ElevenLabs Music offer commercial use on certain terms; check the plan, app redistribution and use in user videos. Fully AI-generated music may not be protectable by copyright.
5. **Commission a composer** later for a signature sound, with written rights for app bundling and user exports.

Keep a record for every track: source, licence, date and a copy of the terms. Some free tracks can still trigger Content ID claims on social platforms, so test exports before launch.

## 9. Publishing notes

Checked in December 2026; verify again before launch.
- Apple Developer Program: US$99 a year. Google Play registration: US$25 once.
- New personal Google Play accounts need a closed test with at least 12 testers opted in for 14 continuous days before applying for production.
- A privacy policy is needed, even if photos stay on the phone.

## 10. Name and competition

- Check "Visi" on the App Store, Play Store and MyIPO, plus domain and social handles. It is a common word, which may be harder to trademark.
- Similar name in the same category: **Vision Board - VISIYA**.
- VISIYA's iOS listing (saved copy, November 2026) shows templates, a gratitude journal, reminders and widgets. It did not describe monthly goals, a month-end review or a year-end video. Try the app to confirm.

## 11. Technical notes (not yet discussed)

Tech stack is undecided.
- Test on-device video generation early on both platforms.
- Artwork must be original or licensed. Music, when added, must be licensed or royalty-free.
- Compress photos to control storage and backup size (up to 108 photos a year).
- Schedule "last day of month" reminders correctly for 28 to 31 days.
- Android battery restrictions can affect reminders.

## 12. Open questions

1. Which music source and tracks, when audio is added?
2. If a user starts mid-year, can earlier months be filled in, and how does the recap treat empty months?
3. What is shared in the monorepo (design tokens, translations, artwork, test fixtures)?

## 13. Suggested next steps in Claude Code

1. Resolve open questions and confirm or reject **[Proposed]** items.
2. Write the PRD with user stories and acceptance criteria.
3. Design onboarding, month screen and recap flow, including mockups for the foldable shapes.
4. Propose architecture and data model with trade-offs.
5. Prototype video export and the widgets early.
