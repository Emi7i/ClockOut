# Calendar (`features/calendar/`)

- Sunday–Saturday month grid; swipe to change month (`SensitivePagePhysics`
  turns the page after ~15% of a drag). Drag the handle below the grid to
  condense to one week (tap toggles).
- Each day cell always reserves room for a cat above the number.
- The agenda below the grid lists **every day of the visible month**, with
  "No event" on empty days. Tapping a date scrolls to it; swiping months
  switches the list (starting at today, or the 1st).
- Cat per log (`CatAssets.forLog`): vacation → Vacation; remote → Remote work;
  bonus → Bonus time; left early → Early leave; otherwise → Worker. Titles:
  "Bonus N minutes", "Left early N minutes", "Just in time", "Remote work",
  "Vacation".
- **Edit pen:** every log row has one. It opens the add popup prefilled and
  titled "Edit log" with a "Save" button and a small red trash can that deletes
  the log.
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

- The header's collapse chevron and "more options" button do nothing yet.
- Tapping a grayed-out day from an adjacent month selects it but can't scroll
  the agenda to it (it isn't in the shown month).
