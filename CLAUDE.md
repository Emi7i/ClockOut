# ClockOut

Flutter app (Android-first) for clocking in/out of an 8-hour shift, with
repeating end-of-shift alerts, a log history, and a calendar view of logs.

## Commands

```
flutter pub get
flutter analyze          # must stay clean
flutter test             # unit, widget, integration and architecture tests
flutter run -d <device>  # `flutter devices` lists them
```

Widget tests load real fonts (Roboto from the Flutter SDK cache, Iceland from
`assets/fonts`). Without that, flutter_test's wide placeholder font causes
false RenderFlex overflow errors.

## Architecture

Clean architecture under `lib/`, state via `flutter_bloc`, storage via
`sqflite`. Layer rules are **enforced by `test/architecture/`** — run the
tests after moving imports around.

| Layer | Path | May import |
|---|---|---|
| Core | `core/` (constants, utils, services) | nothing app-specific |
| Domain | `domain/` (entities, repositories, use cases) | core |
| Data | `data/` (DB, DTOs, mappers, repo impls) | domain, core |
| Common widgets | `common_widgets/` | core only — **not** domain, data or features |
| Features | `features/<name>/{bloc,screens,widgets}` | domain, core, common_widgets |

- Features must not import data, other features' blocs, or repositories from
  `screens/` / `widgets/` (blocs may use repositories).
- `lib/app_shell.dart` owns navigation: tab 0 Clock, tab 1 Logs, Settings as an
  overlay, Calendar as a pushed route (calendar icon in `AppTopBar`).
- DI happens in `lib/main.dart`; `GetLogsUseCase` and `LogRepository` are
  provided through `RepositoryProvider`.
- UI uses `package:material_ui/material_ui.dart`, not `material.dart`.
- Tokens live in `core/constants` (`AppColors`, `AppTextStyles`,
  `AppDimensions`). Add new colors/styles there rather than inline.
- **Cat colours** are the colours in the cat SVGs, one per kind of day:
  `AppColors.bonusGreen`, `vacationPink`, `remotePurple`, `workerBlue`,
  `lateRed`. Reuse them for anything that marks that kind of day (agenda,
  bank ring, Night stats) instead of adding a new shade.
- The live accent color is the user's pick:
  `Theme.of(context).colorScheme.primary` (never hard-code the default).

## Design

The app is being **redesigned from Figma** ("Orbit App – Earth Day Night",
file `XPIeLgaUoCSYFzCVQ5coOY`). The calendar screen (node `55:4335`) is the
first redesigned screen: Roboto, near-black surfaces, accent color taken from
the user's setting where Figma uses blue. The Clock tab is the animated
Day/Night **home scene** (below). Settings follows its own Figma mock (node
`118:646`, "Settings screen mock", below). Logs
still uses the old layout until it is redone (it now shares the new fonts).

Cats and icons are SVG (rendered with `flutter_svg`). The home scene's art is
transparent PNGs in `assets/home/`, one per independently animating layer
(stars are ONE image, exported at 3x: 1164 × 1725 px, placed in a 388 × 575 box in `scene_backdrop.dart`; if you re-export it at another size, change the box height there). Orbit lines are vector paths drawn in code. Don't cling
to Figma: tune values in code, in the one place noted below.

## Business rules

### Logs and bonus time
- Shift standard is **8 hours** (`AppConstants.shiftDuration`).
- Clocking out *after* the shift end rounds **down** to 30-minute steps
  (`LogEntry.computeBonusTime`), so 15 minutes over adds nothing and is still a
  normal shift. Clocking out *before* the shift end gives the exact deficit.
- `LogEntry.status`: `onTime` (bonus 0), `early` (positive bonus), `late`
  (negative bonus, i.e. left early).
- **There is only ever one log per day.** The calendar indexes logs by day and
  would only show one if two shared a date. Starting a shift on a day that
  already has an entry asks to override; the old entry is replaced only when
  the new shift is **saved** (clock-out), inside one transaction.
- **Grace period:** a clock-out less than `AppConstants.clockOutGracePeriod`
  (10 min) after clock-in writes **no log** and the UI toasts "Session too
  short – not saved". `ClockOutUseCase` returns a `ClockOutResult`
  (`saved`).
- **Log types** (`LogType`, `LogEntry.type`): `normal` (clocked in/out in the
  app), `remote` (`onlineWork`) and `vacation` (`vacation`, DB column added in
  schema v3). Remote and vacation days are **added manually** (never clocked
  through the app) and have a zero bonus. A **remote day is a regular shift of
  exactly 8h** (starts at `AppConstants.remoteDayStart`, 09:00) that skips the
  overtime and early-leave rules, so it counts as 8h worked; a vacation day
  has no clock times. A day can't be both remote and vacation.
- **Time bank:** the balance is the **starting balance** (one number, table
  `TimeBank`, default 0) plus the sum of every log's `bonusTime`
  (`bankBalance` in `domain/stats/ledger_stats.dart`,
  `CalendarState.bankBalance`). Bonus adds, leaving
  early subtracts. A vacation with **"Use time from bank"** is stored with a
  bonus of −8h (`LogEntry.usedBank`, no extra DB column), shows "Used time from
  bank" under "Vacation" in the agenda, and takes a full day from the bank. The
  balance may go negative and can always be taken from.
- **Adjusting the bank:** `AdjustBankUseCase(wantedBalance)` sets the starting
  balance to `wanted − Σ bonuses`, i.e. adds or subtracts exactly the
  difference; the logs are never touched, and later logs add on top. It is
  reached from the **"Adjust bonus balance"** row in Settings (below).
  "Delete all logs" empties the
  logs but keeps the starting balance. Schema **v4** only added the `TimeBank`
  table: older databases open with every row intact and a starting balance of
  0, so the bank total never moves (`onOpen` re-creates the table if a v4
  database lacks it). Schema **v5** added `UserSettings.annual_vacation_days`
  (default 22), `remote_days_per_week` (default 1), `alarm_sound_enabled`
  (default 0) and `theme_mode` (default `'dark'`); older databases get the
  defaults, every other setting
  untouched. (The latest release is v3, so v4 and v5 are unreleased and new
  settings columns go into the v5 step: `_v5SettingsColumns` in
  `database_helper.dart`. `onOpen` adds any of them a v5 database made earlier
  in development lacks.) Day rules live in `domain/logs/day_rules.dart`.
- **Counters are calculated, never stored** (`domain/stats/ledger_stats.dart`,
  `now` always passed in): vacation = the yearly allowance (the **"Vacation
  days per year"** setting, `UserSettings.annualVacationDays`, 22 until changed,
  1–60; `AppConstants.annualVacationDays` is only the default) a calendar year
  minus the vacation logs dated that year (a bank-paid vacation is paid from the
  bank and does **not** use one of the days); a new allowance applies to the
  current year at once (left = new − taken, never below 0); remote = the weekly
  allowance (the **"Remote days per week"** setting,
  `UserSettings.remoteDaysPerWeek`, 1 until changed, 0–7; 0 = no remote days,
  the comet sits at the end) a week (Sunday–Saturday) minus the remote logs
  dated in the week. Nothing stops the user from logging more remote days than
  the allowance; it only moves the counter. The year and the week are windows:
  January 1 gives the vacation days again, Sunday gives the remote days again,
  nothing carries over. (22 and 1 below are the defaults.) `totalBonusEarned`
  (sum of the positive bonuses) is for a future Progress tab.
- Manual logs are made in the calendar's **add/edit popup** (`LogEditorPopup`)
  and built with `LogEntry.manual`. Normal entries need both times (leave after
  enter) and get a computed bonus. A day that already has a log can't get
  another.
- Adding, editing and deleting single logs happens **only** in that popup. The
  old edit dialog and the Logs tab's edit mode were removed.

### Calendar screen (`features/calendar/`)
- Sunday–Saturday month grid; swipe to change month (`SensitivePagePhysics`
  turns the page after ~15% of a drag). Drag the handle below the grid to
  condense to one week (tap toggles).
- Each day cell always reserves room for a cat above the number.
- Agenda below the grid lists **every day of the visible month**, with
  "No event" on empty days. Tapping a date scrolls to it; swiping months
  switches the list (starting at today, or the 1st).
- Cat per log (`CatAssets.forLog`): vacation → Vacation; remote → Remote work;
  bonus → Bonus time; left early → Early leave; otherwise → Worker. Titles:
  "Bonus N minutes", "Left early N minutes", "Just in time", "Remote work",
  "Vacation".
- **Edit pen:** every log row has one. It opens the same popup the add button
  opens, prefilled and titled "Edit log" with a "Save" button and a small red
  trash can in the top right (deletes the log).
- **Add button** (`AddLogLauncher`, bottom right): one controller turns the plus
  180° + 45° (0.625 turns — only the plus, not its frame) while the popup
  scales up in the middle of the screen (scaled to nearly full width), over a
  dimming tap-to-close scrim that leaves the button undimmed.
- **Popup layout** (Figma node `64:5813`), all centered: title, **Type** slider
  (Normal / Remote / Vacation), then the date and Time enter / Time leave
  (remote disables the times). Choosing **Vacation** replaces everything below
  the type with a **From / To** date range (one range picker), saving one
  vacation log per day. Days that already have a log are skipped. Editing a
  vacation can stretch it over more days. The type slider only rests on its
  three keypoints: tapping a segment slides the thumb there, dragging snaps to
  the segment under the finger.

### Clock lifecycle (`ClockBloc`)
- **Clock in** starts a session and schedules alerts for shift end (T + 8h).
  If the day already has a log, `ClockIdle.conflictingLog` is set and the
  screen asks first (`ClockInRequested(confirmedReplace: true)` after yes).
- **During the shift** a timer counts down. The user can edit `clockedInAt`;
  the end time is recalculated and all pending alerts are rescheduled.
- **At shift end** the home scene shows the "End shift" sign with a countdown
  to the next alert (see `ShiftPanel` below), and alerts repeat every
  `alarmDelayMinutes` (e.g. 30) indefinitely until the user clocks out.

### Home scene (`features/clock/screens/home_screen.dart`, `widgets/scene/`)
One `progress` value (0 = Day, 1 = Night) drives every layer from the keyframe
tracks in `scene_timeline.dart`. It plays at a fixed speed
(`AppConstants.sceneDuration`) after a swipe (`SceneSwipe`); dragging never
scrubs it. `HomeScreen` owns one `AnimationController` per concern: scene,
Start Shift intro (once, `shiftIntroDuration`), clock-out lap
(`clockOutLoopDuration`) and the always-running decorative ring.
- **UFO:** after Start Shift it flies in and then rides a ring above Earth. Its
  position is **computed from the persisted clock-in time** over 8h
  (`shiftOrbitFraction`, `ufo_pose.dart`), never from an in-memory 8h
  animation, so it survives app restarts. It stays at the end until the user
  clocks out, then the clock-out sequence plays.
- **Caption (Figma `90:990`):** "Feeding cats ..." curved above the dashed ring,
  centred on its top (`ShiftCaption`, `curved_text.dart`: every glyph is placed
  along the ring's ellipse once, only the dots are repainted). The three dots
  loop none → . → .. → ... (`AppConstants.captionDotsLoop`). It fades in only
  once the UFO has landed (`ShiftTimeline.captionFade`), hides during the
  clock-out lap and follows the Day/Night fade with the rest of `ShiftLayer`.
  The caption **changes every full hour of the shift** and is *calculated*,
  never stored: `CaptionPool.captionAt(clockedInAt, now)` deals the 10
  captions in an order seeded by the clock-in time (all ten before any repeat,
  so none repeats inside an 8 h shift; same text after a restart). `HomeScreen`
  re-reads it on every bloc tick. Not carried across shifts. Tune the distance
  to the ring in `ShiftCaption.gap` and the size in `ShiftCaption.fontSize`
  (18: Figma's 16 plus 2).
- **Top bar (`common_widgets/glass_top_bar.dart` `GlassTopBar`, Figma
  `36:4521`, "Liquid glass"):** four pieces of smoked glass in a row: Settings
  (gear), the clock (the time, Iceland 24, in the user's 12/24 h format), the
  **Alarm button** and the Calendar. They replace the old gear, time text and
  calendar icon on the home scene (Logs still uses `AppTopBar`).
  **Everything that is blue in Figma is the user's accent colour**
  (`Theme.of(context).colorScheme.primary`): the icons, their glow (a tight and
  a wide soft shadow, drawn as blurred copies of the icon), the clock's digits,
  the light along the bottom of each button, the faint glow around the glass,
  and a little of it in the bottom of the glass and in the rim
  (`GlassLook.lit`). Nothing is hard-coded cyan; the neutral glass colours are
  `AppColors.glass*` / `graphite*`. The art is four SVG files
  (`assets/icons/glass_*.svg`; the stroke is recoloured at run time, and the
  Alarm button's speaker and its waves, `glass_alarm_*.svg`, are two files, as
  in Figma); the glass itself is
  painted in code (`GlassSurface`, `glass_surface.dart`) so it can take any
  accent. It is laid out as the 388-wide Figma frame (buttons 57 × 54) and
  scaled by the screen's width like the scene; its height is
  `AppDimensions.topBarHeight` (scaled). The **Alarm button is the alarm
  toggle**: lit (accent) = on, graphite with a grey speaker = off (Figma draws
  the off state as a second button below; it is the same button). Tapping it
  sends `AlarmToggled` (`LiveClockTopBar` reads `alarmEnabled` from
  `ClockBloc`, with or without a shift). With no shift running the setting
  lives in the idle state and the next Start Shift uses it; ending a shift and
  coming back to the app (`ClockStarted` on resume) keep it. Switching it while
  an alarm rings silences that ring and the sign goes back to "End shift". It is
  remembered across restarts: see **Alarm sound** under Settings (the button and
  the Settings switch are the same setting).
- **Running-shift screen (`ShiftPanel`, Figma `36:4521`, `90:777`, `94:2730`):**
  everything around the landed UFO, picked by `shiftPanelMode(ClockActive)`;
  it appears only once the UFO has landed (`ShiftTimeline.panelFade`), fades
  with the Day scene and when the shift ends. It is dumb: it reports taps and
  `HomeScreen` decides what they do.
  - *running* (time left): "Change start time" (time picker, a future time
    means yesterday: `pickedStartTime`, then `ClockInTimeEdited`), "Shift
    started at 8:00 am", the time remaining (`DurationFormatter.remaining`,
    rounded up to the minute) and "End shift early" (asks first, then
    `ClockOutRequested`). This screen is drawn **1.4 times bigger than Figma**
    (`_RunningScreen.size`); the longest countdown is shrunk to fit the width.
    The two buttons use the exported art in `assets/buttons/` (3x PNGs with
    border and corners; the label is a real `Text`). The End shift / Stop
    alarm sign is **not** scaled.
  - **Each of these screens looks the same on every phone.** Its positions are
    plain design-pixel coordinates as they look on the **reference phone** (the
    one they were tuned on by eye: a Samsung Galaxy A55, 384×832 dp,
    `SceneLayout.referencePhoneWidth/Height`), constants at the top of
    `_RunningScreen` and `_SignScreen`. The screen is ONE BLOCK: its top edge
    sits at the same **share of the screen's height** as on the reference phone
    (`SceneLayout.followingHeight(designTop:)`, applied by placing things with
    `bottomAnchored: true`), so a taller phone puts it proportionally lower and
    a shorter one higher, and its things keep their places relative to each
    other (only scaled by the width, so the "Change start time" button keeps its
    gap to the sign). On the reference phone the shift is exactly 0. It also
    **never rises above the top bar**: `SceneLayout.keepBelow(floor, designTop:)`,
    the floor being the status bar + `AppDimensions.topBarHeight` (76 at the 388
    frame, scaled with the width like the bar; a test checks it against the
    real bar) + `ShiftPanel.topBarGap`. The sign does not
    jump when the button above it fades. No offset formulas: to move something,
    change its coordinate. (The Earth, the Night text and the caption stay
    anchored to the bottom, and the Start Shift card to the top, as before; the
    caption is tied to the ring.) If these screens look off on another phone,
    tune `referencePhoneHeight`, or the coordinates.
  - *over* (8 h done, nothing ringing): the glass "End shift" sign and "Next
    alarm in 30 min 15sec" (this whole screen, ringing too, sits lower than
    in Figma), with the same "Change start time"
    button 28 px above the sign (`_SignScreen._pillGap`; it fades away while an alarm rings and back when it is stopped; the
    bloc clears its ringing flag and old next alarm when the start is edited,
    since that stops every alarm). The countdown is `ClockActive.nextAlarmIn` or, when
    the bloc does not know it yet (after a restart), `nextAlarmAfter(...)` from
    the clock. Tapping the sign clocks out (guarded against a double tap) and
    the existing clock-out sequence brings the UFO home.
  - *ringing*: the same sign says "Stop alarm" (`AlarmStopRequested`); once the
    alarm is stopped it becomes "End shift" and the countdown fades in.
  A ringing alarm sends the scene back to Day, and `AppShell` brings the Clock
  tab to the front (closes the calendar and Settings). Each text line is placed
  at its Figma position because Figma's line spacing for Iceland differs from
  Flutter's.
- **Swipe hints = Figma's "sliding arrows" (`swipe_hint.dart` `SwipeHints`,
  `sliding_arrows.dart` `SlidingArrows`), also a button:** three small chevrons stacked above
  the Earth, centred, whose brightness slides in a loop (`arrowOpacity`:
  Figma's keyframe times, its opacities rounded to the nearest 5 %, the
  `cubic-bezier(.37,0,.63,1)` ease), with a word under them in Iceland 16,
  white at 60 %. The pictures are decoration (`IgnorePointer`, hidden from screen
  readers; a swipe that starts on them still swipes), but the arrows and their
  word are ONE tap area (80 × ~60 design px, `SlidingArrows.onTap`; a button
  "Show statistics" / "Show shift" for screen readers): a tap does exactly what
  swiping that way does, because both call `playScene` (`scene_swipe.dart`, the
  one place that moves the scene: constant speed, turns around from where it
  is; a ringing alarm uses it too). Day tap → Night, Night tap → Day. A hint can
  be tapped only while it is mostly visible (`SwipeHints.tappableAbove`, 50 %),
  so the Day one cannot be while the UFO flies. **Day, always** (Figma
  `94:2730`): arrows pointing up and "statistics", 2 s loop, shown only while the
  UFO is PARKED: on the idle screen (above the Start Shift card) and on the
  running-shift screens (landed). It hides from the tap on Start Shift until
  the UFO has landed and the timer is there, and from End shift (the lap, then
  the UFO flying home) until the Start Shift card is back
  (`ShiftTimeline.dayHintFade` from the intro, plus a lap flag); it also goes
  with the Day scene. **Night** (Figma `3:3`): the same arrow turned over (pointing down)
  and "shift": Day's animation turned a half turn (same wave, timing and 2 s loop;
  each arrow plays its opposite's part), so the light travels DOWN (top, middle,
  bottom) where on Day it travels UP; Figma's own Night wave (padded to 3.5 s
  with a rest) is not used. With the Night bodies (also with no shift). One art file, `assets/icons/sliding_arrow.svg` (the
  transparency is in the file). Both sets sit at Figma's Day position raised by
  `SlidingArrows.liftUp` (20 design px, one constant), and Night uses the Day
  slider's exact position (arrows and label together; Figma has Night 4 px
  right and 6 px lower), anchored to the bottom
  like the Earth and the caption (388×764 frame), so they keep their distance
  from the Earth on every phone; on a very short 16:9 phone there is no room
  for them between the Start Shift card or the End shift countdown and the
  Earth.
- **Debug (debug builds, shift active only):** a ×1/×`debugTimeScale` toggle
  for the UFO's orbit (the timer and alarms keep real time; to preview the
  shift-over state use "Change start time" ≥ 8 h ago).
- **Night:** three bodies on vector orbits (`orbit_paths.dart`): Vacation
  (comet), Remote (comet) and Bonus (moon). Solid line behind a body, dashed
  ahead. Tap a body (≥48 px target) to select it: selection ring and its text
  (there is no Convert: the yearly vacation days are a setting). The text (`NightReadout`,
  Figma "Home – Night") is plain Iceland 32, no card, one block per body at its
  own spot, cross-fading on selection, with the number in the cat colour:
  "Vacation days: 14/22" and "Remote: 1/1 left this week" (both left/total of
  the user's allowances),
  "Bonus earned: 2 hours 3 minutes" (both lines Iceland 32; the **time-bank balance**, minus sign when
  overdrawn; not `totalBonusEarned`). Wording lives in `night_readout_text.dart`.
  Track math is pure Dart in
  `domain/tracks/`: vacation progress = share used; remote 0 = available /
  1 = used (week Sunday–Saturday); bonus = (bank mod 8h) / 8h, an exact
  multiple stays full, ≤0 is empty.
- **Data:** every Night number is real. `NightStatsCubit` (injectable `now`)
  calculates the bank, vacation left and remote left from the logs and the
  starting balance. It refreshes on open, when the scene moves to Night, after
  every clock-out, when the app resumes (`WidgetsBindingObserver` in
  `HomeScreen`) and by itself at the next midnight (a timer), so the year and
  week roll over. `NightTrackValues.fromStats` turns its state into the bodies.
- **Tune in one place:** timing/look constants are in `AppConstants`
  (`sceneDuration`, `shiftIntroDuration`, `ringTurnsPerSecond`,
  `ringOpacity`, `clockOutLoopDuration`, `debugTimeScale`,
  `sceneSwipeMinDistance`); orbit shapes in `OrbitCurves`.
- Tests: the repeating ring ticker means `pumpAndSettle` never settles on
  `HomeScreen`; pump by duration instead.

### Settings (`features/settings/`)
Figma "Settings screen mock" (node `118:646`, 369 × 755): a white back chevron and
title, then four **sections**, each a heading and a list of cards. In the mock
only the section names and the card styling are real; its card text and
squiggle icon are placeholders, so each card keeps its own label and icon.
Everything is laid out in the mock's design px (`AppDimensions.setting*`, frame
`settingsDesignWidth`) and scaled by the screen's width (`s = width / 369`; the
widgets take a `scale`).
- **Sections** (`SettingsScreen._section`, heading `SettingsSectionHeader`:
  "> name" in Iceland 24 `AppColors.settingSection`, with the fading line under
  it: a 1 px gradient drawn in code, white (`AppColors.settingSectionLine`) to
  fully clear, **not an image**. The name's text sits in an `OverflowBox`:
  Iceland's line is taller than the 21 px band, and a `Text` in a box shorter
  than its line clips itself):
  `> ui` (accent colour, clock format, theme), `> shift timer` (time delay, alarm
  sound), `> work rules` (adjust bonus balance, vacation days, remote days) and
  `> other` (fix delayed alerts: asks for notifications, exact alarms and
  **exempting the app from battery optimisation** (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`,
  the usual cause of late alerts), and always answers with a snackbar, because
  when all is already granted the system shows nothing; then the red **Delete all Logs** button, which
  is a card-sized item of the list, not pinned any more). A new setting goes
  under the section it belongs to; a new section is another `_section` call.
- **No bottom nav bar.** `SettingsScreen(onBack:, alarmSoundEnabled:,
  onAlarmSoundChanged:)` is all it takes (the last two come from `AppShell`, see
  **Alarm sound** below). It is a flag in `AppShell`, not a route, so `AppShell` wraps it in a `PopScope`: the system
  back gesture closes Settings instead of leaving the app.
- **Header** (`_SettingsHeader`): a plain white **"<" typed as text** (Iceland 40,
  same style as the title; not an image and not the glass button, so
  `GlassIcon.back` is unused for now), lifted `_arrowLift` (4.6 px) because
  Iceland draws "<" low, so it reads as one line with the title; its tap area is
  ≥ 48 dp. The title
  "Settings" in **white** Iceland 40 (`AppTextStyles.settingsTitle`; it is not
  in the accent colour). The first heading starts at y = 85.
- **Cards** (`SettingsRow`): 300 × 64, `AppColors.settingCard` (#161616),
  radius 10, no border; the icon in a 51 × 45 box (`calendarBackground`,
  radius 10) in the accent colour; the name in Iceland 20 white (two lines at
  most); values at the right in the accent (Iceland 20; not in the mock). 11
  between cards, 18 between sections. The headings start at x = 16 (the mock's 25
  / 18 / 16 / 16 was uneven) and share the cards' right edge. Add a setting by adding a `SettingsRow`.
- **Theme** (third card of `> ui`; not in the Figma mock): a **dropdown**,
  `SettingsDropdownRow<T>` (`settings_dropdown_row.dart`, a `SettingsRow` whose
  right side is the current choice and an arrow, opening a `PopupMenuButton`
  under it: tapping the card or the choice both open it; the menu is a
  `calendarBackground` card with an accent hairline, the current choice in the
  accent). Options **Light**, **Dark**. It is a normal setting of the settings
  row: `AppThemeMode` (`domain/entities/app_theme_mode.dart`, `dark` default,
  anything unknown reads as dark) in `UserSettings.themeMode` /
  `SettingsLoaded.themeMode`, event `ThemeModeChanged`, column
  `UserSettings.theme_mode` (schema v5, in `_v5SettingsColumns`), written with
  the whole row like the rest. **Light applies to the Calendar and Settings
  only** (home scene unchanged): `AppShell._Themed` wraps them in `ScreenTheme`
  (`common_widgets/screen_theme.dart`), which gives the subtree a light Material
  theme plus `AppPalette.light` (`core/constants/app_palette.dart`, a
  `ThemeExtension`: white screen, black text). Those screens read colours with
  `AppPalette.of(context)` (dark = the old `AppColors`, so Dark is unchanged);
  the calendar uses the light cat art (`CatAssets.themed`). The old Logs screen,
  nav bar and the old alarm-ringing screen were deleted (`LogsBloc` stays: Settings'
  delete-all uses it).
- **Alarm sound** (card after "Pick time delay", a `Switch` on the right; tapping
  anywhere on the card flips it): the **same setting as the home scene's Alarm
  button**, remembered across restarts. It lives in its own column,
  `UserSettings.alarm_sound_enabled` (schema v5, default off), read and written
  with `UserSettingsRepository.getAlarmSoundEnabled` / `setAlarmSoundEnabled`
  and **deliberately not in `UserSettings` / `UserSettingsDto`**: `SettingsBloc`
  writes the whole row from what it loaded, so a copy there would be put back
  (stale) by the next change of any other setting. `ClockBloc` owns it: both the
  button and the switch send `AlarmToggled`, whose handler writes the column and
  the running shift's flag and reschedules the notifications. The app opens on
  the saved value (`ClockStarted` with no shift, `_savedAlarmSound`: unreadable
  = off). `AppShell` hands the switch its value (from `ClockBloc`) and its
  callback, because `features/settings` may not import the clock's bloc.
- **Adjust bonus balance** (first card of `> work rules`, above "Vacation days
  per year"): the card shows **no value** on the right. Tapping it first opens a
  warning dialog ("Changing this will change your current balance. Are you sure
  you want to continue?", Cancel / Continue); only Continue opens the dialog
  below (`SettingsScreen._adjustBonusBalance`, which opens the editor after the
  warning has closed; nothing happens while the balance is still being read).
  The dialog sets the
  balance the user WANTS, not a change (`AdjustBankUseCase`): a Bonus /
  Overdrawn switch plus Hours and Minutes boxes (digits only, prefilled from the
  balance; minutes may pass 59, "2 h 90 min" is 3 h 30 min; an empty box is 0),
  with a live preview of the new balance and "Now: …" under it. Set with nothing
  changed writes nothing (the use case sees a zero difference). `BankBalanceCubit`
  (`settings/bloc/`) holds the balance and calls the use case; `AppShell` creates
  it around the Settings screen (`main.dart` provides `AdjustBankUseCase`;
  **`lazy: false`**: no widget looks it up until the row is tapped, and a lazy
  cubit would still be reading the balance on that first tap), so
  the dialog is handed the cubit by the screen: a dialog is a sibling route of
  `AppShell` and cannot read it from its own context. The home scene reads the
  bank again every time it opens, so the Night moon is right when Settings
  closes.
- **Vacation days per year** and **Remote days per week** (the other two cards
  of `> work rules`, after "Adjust bonus balance"; the right-hand side reads
  "22 days", "1 day"): both dialogs are one `DayCountEditor`
  (`day_count_editor.dart`: a − / + pair and a slider, an optional note line
  under it) with other limits: `AppConstants.minAnnualVacationDays` (1) to
  `maxAnnualVacationDays` (60), and `minRemoteDaysPerWeek` (0) to
  `maxRemoteDaysPerWeek` (7). Set sends `VacationDaysChanged` /
  `RemoteDaysChanged` to `SettingsBloc`, which clamps and saves. The bloc writes
  the WHOLE settings row through one `_save`, so a new setting must be added
  there and to `SettingsLoaded`, or the next change of another setting would
  reset it. `NightStatsCubit` reads both numbers (`GetDayAllowancesUseCase`) on
  every refresh, so the Night text is right the next time the scene moves to
  Night.
- **Dialogs** (accent colour, alarm delay, vacation days, remote days, bonus balance, delete all logs) all use
  `SettingsDialog`: the popup's card (`calendarBackground`, accent hairline,
  title with a short accent underline), a grey Cancel and a confirm button in the
  accent (`negative` for delete). Its label turns dark on a pale accent.
- The accent picker's built-in hex label is switched off (`labelTypes: []`) and
  the hex code is plain text: `flutter_colorpicker` is built on
  `package:flutter/material.dart`, whose dropdown cannot find its `Material`
  under `material_ui` (it throws in debug builds).

### Alerts
Alarm sound and notifications are decoupled:
- The **alarm toggle** (the Alarm button of the home scene's top bar, and the
  "Alarm sound" switch in Settings) controls only the loud hardware alarm
  (`alarm` package).
- Notifications (`flutter_local_notifications`) are **always** scheduled and
  wake the screen. Toggle on → paired with the alarm; off → a silent
  notification.
- **"Stop alarm"** (the sign on the home scene; `AlarmRingingScreen` is no
  longer pushed, the file is unused) silences the current ring but keeps the
  user clocked in; the countdown to the next repeat continues and the sign
  becomes "End shift".
- The loop survives app kills: dismissing a notification while the app is dead
  reads its payload (delay, sound preference) and schedules the next repeat.
- The active session and alarm toggle are persisted in SQLite, so reopening
  the app resumes the countdown and re-syncs alarms.

### Entities
- `ActiveSession`: `clockedInAt`, `nextAlarmIn`, `alarmEnabled`.
- `LogEntry`: date, bonus time, clock in/out, `userEdited`, `onlineWork`,
  `vacation`.
- `ClockOutResult`: the ended session and whether it was `saved` (false inside the grace period).
- `UserSettings`: accent color, clock format (12/24h), `alarmDelayMinutes`,
  `annualVacationDays`, `remoteDaysPerWeek`, `themeMode` (`AppThemeMode`).

## TODO / known gaps
- **Theming:** only the dark cat set is used. Light variants exist in
  `assets/cats/` (`*_cat.svg`); switch in `CatAssets._variant` when light mode
  is added. The **Theme** setting (Light / Dark) is saved but not applied yet
  (phase 2): the app has no light colours, the `AppColors` are all dark and
  `main.dart` is `ColorScheme.dark`.
- **Calendar:** the header's collapse chevron and "more options" button do
  nothing yet. Tapping a grayed-out day from an adjacent month selects it but
  can't scroll the agenda to it (it isn't in the shown month).
- **Redesign:** bring the Logs screen to the new Figma style; add the new nav
  bar (`AppNavBar` is still used by Logs only; Settings no longer has one).
- **Home scene:** `AlarmToggle` in `common_widgets` is unused now that the Alarm
  button of the top bar is the toggle. `AlarmRingingScreen` is unused and can
  go.
- **Vacation cat is a placeholder** (`assets/cats/vacation_cat*.svg`) — replace
  with the real light and dark art.
- **Time bank balance** is shown on the Night moon and in the calendar, and can
  be set from Settings.
- **Hours totals:** `LogsBloc` sums hours from clock times, so a remote day
  counts as its 8h but a vacation day counts as 0h. Undecided: whether
  vacation should count toward the weekly/monthly totals.
