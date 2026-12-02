# Calendar (`features/calendar/`)

- Sunday–Saturday month grid; swipe to change month (`SensitivePagePhysics`
  turns the page after ~15% of a drag). Drag the handle below the grid to
  condense to one week (tap toggles).
- **Month/year picker:** tapping the header title ("Nov 2026 ⌄") opens a small
  dialog (`showMonthYearPicker`): year arrows plus a 3×4 month grid, styled like
  the day cells (selected = accent pill, this month = accent outline). Tapping
  the year opens the built-in `YearPicker` list. Picking a month dispatches
  `CalendarMonthChanged`; `MonthPager` follows the bloc's `visibleMonth` and
  jumps there, and the agenda restarts at today or the 1st like a swipe. The
  selected day is unchanged. Range 2000–2100.
- **Go to today:** the header's three-dots menu has "Go to today". It shows
  today's month and selects today (`CalendarTodayRequested`), and the agenda
  scrolls to today's section.
- **Delete logs in a range:** the same menu has "Delete logs…".
  It opens the date range picker (starting on the selected day); only days that
  have a log count. No logs in the range → a snackbar, nothing else. Otherwise
  a confirmation says how many logs will go, and Delete removes them in one
  transaction (`LogRepository.deleteLogs`, `CalendarLogsDeleted`) and reloads
  once. A snackbar then offers **Undo** for a few seconds: `CalendarLogsRestored`
  re-inserts the same entries with their old ids, except days that got a new
  log in the meantime (one log per day). Undo is gone once the snackbar is.
- Each day cell always reserves room for a cat above the number.
- The agenda below the grid lists **every day of the visible month**, with
  "No event" on empty days. Tapping a date scrolls to it; swiping months
  switches the list (starting at today, or the 1st).
- **End of month:** the agenda ends with the "End of month" card, and
  scrolling stops there (`EndOfMonth`; art `assets/ui/end_of_month.png` for the
  light theme, `end_of_month_dark.png` for the dark one). The card is as tall as
  the Add button reaches (`AddLogLauncher.clearance`), so the last day's edit
  pen scrolls clear of the button; the art is centered and narrows on small
  phones to stay beside the button.
- Cat per log (`CatAssets.forLog`): vacation → Vacation; remote → Remote work;
  bonus → Bonus time; left early → Early leave; otherwise → Worker. Titles:
  "Bonus N minutes", "Left early N minutes", "Just in time", "Remote work",
  "Vacation".
- **Edit pen:** every log row has one. It opens the add popup prefilled and
  titled "Edit log" with a "Save" button and a small red trash can that deletes
  the log, then offers Undo in a snackbar (same as the range delete below).
- **Add button** (`AddLogLauncher`, bottom right): one controller turns the
  plus (only the plus, not its frame) while the popup scales up in the middle
  of the screen over a dimming tap-to-close scrim that leaves the button
  undimmed.
- **Popup layout** (Figma `64:5813`), all centered: title, **Type** slider
  (Normal / Remote / Vacation), then the date and Time enter / Time leave
  (remote disables the times). **Vacation** replaces everything below the type
  with a **From / To** date range (one range picker), saving one vacation log
  per day. Days that already have a log are skipped. Editing a vacation can
  stretch it over more days. The type slider only rests on its three
  keypoints: tapping a segment slides the thumb there, dragging snaps to the
  segment under the finger.

## Gaps

- Tapping a grayed-out day from an adjacent month selects it but can't scroll
  the agenda to it (it isn't in the shown month).
