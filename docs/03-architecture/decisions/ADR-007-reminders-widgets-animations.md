# ADR-007: Reminders, widgets, foldable layout and animations

Status: **Approved (2026-12-30)**, TASK-017. Sources: [research log](../RESEARCH-LOG.md).

## Reminders (REM-1 to REM-9)
One pure rule, `PlanRemindersUseCase`, gives the dates from the goals, settings and clock. Shared fixtures cover 28 to 31 days, leap years, a goal added or deleted mid-month, time zone changes and each switch.

| | Android | iOS |
|---|---|---|
| Scheduling | `AlarmManager.setAndAllowWhileIdle`, next reminder only | Calendar notifications for the next 24 months (at most 48) |
| Re-planned | After a reminder fires, on app start, goal or setting change, restart, time or time zone change, app update | On app start and on goal or setting change |
| At the moment of sending | Checks again whether the month **the reminder was planned for** has a goal | Already correct, because a goal change re-plans |

- **Android timing:** without a special permission, Android does not promise the minute. Google documents delivery within one hour, later in battery saver (R5). The exact kind needs a permission the user must grant in system settings, or one that Google Play limits to alarm and calendar style apps. The user accepted the delay (plan, U2).
- **Opening a month:** a reminder or widget tap carries only a year and month. The app accepts it if it is a real month within the stored years, otherwise it opens the current month. Other apps can send the same link, so nothing else is read from it.
- The notification shows only the approved question, never the goal text, because it can appear on a locked screen.
- iOS keeps a limited number of waiting notifications, 64 (from memory, unverified); 48 fits.

## Widgets (WID-1 to WID-6)
The app writes a small **snapshot** after each change: for this month and next, the month, goal and one small photo. The widget reads only the snapshot. When "hide" is on, the goal and photo are **not written into it**, so they cannot leak.

| | Android | iOS |
|---|---|---|
| Toolkit | `RemoteViews` layouts, no library | WidgetKit |
| Font | Bundled font if spike S2 passes on every test launcher, otherwise the system font (GEN-8) | App font, bundled with the extension |
| Month change | Alarm at midnight on the 1st, which may be late like the reminders, plus a daily refresh as a safety net | Timeline entry dated the 1st |
| Shared data | App's private storage | App Group container, outside device backup |

- Spike S2 is likely to end in the system font: several developer reports say bundled fonts do not work in RemoteViews (R13).
- iOS tinted and clear home screens recolour widgets. In those modes the photo is shown without colour and text stays readable (R14).
- RemoteViews is chosen over Glance 1.2.0 because the widget is one picture and two texts, Glance cannot use app fonts (ADR-001), and it avoids a library.

## Foldables and tablets (LAY-1 to LAY-9)
- The layout is chosen from the window: two panes at 600 wide or more when each pane is at least 280 (DESIGN.md). A shared fixture lists window sizes and the expected layout.
- Fold position: Android from Jetpack WindowManager; iOS from `reservedRegions(kind: .division)`, on iOS 27.1 and later only (R2). The gap between panes sits on it. On iOS 26.0 to 27.0 there is no fold to ask about, and the window width alone decides (ADR-002).
- `ArrangementView` (iOS) and Android's list-detail scaffold are not used: both decide for themselves when to split, and the two apps must match one rule.
- Month, scroll position and draft text are kept in the view model and saved state, not in the layout.
- **iPhone Duo can show toolbars vertically at the side.** This is behaviour the OS owns; screens use standard toolbars so it works. How the Month screen looks there is undrawn (plan, decision U6).

## Animations (S15, S16)
- **Lottie:** `lottie-compose` 6.7.1 on Android and `lottie-ios` 4.6.1, from its prebuilt package `lottie-spm`. Both Apache 2.0. Files are bundled; nothing is fetched.
- Size: 0.57 MB of library files on Android before shrinking. On iOS the framework is 2.2 MB, about 0.8 MB compressed (measured).
- Dark mode recolours the named groups (`c-slot` and so on). Spike S3 tests this and playback; separate dark files are the fallback.
- Alternative: draw the four animations in Compose and SwiftUI. No library, but each would be hand-made twice and drift from the approved files.
- Lottie is used only for these four files.
