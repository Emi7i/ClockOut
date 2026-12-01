# Business rules

Domain behaviour that is not obvious from the code. Code comments stay short and
point here for the *why*. Symbols named below are where the rule is implemented.

## Logs and bonus time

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
  short – not saved". `ClockOutUseCase` returns a `ClockOutResult` (`saved`).
- **Log types** (`LogType`, `LogEntry.type`): `normal` (clocked in/out in the
  app), `remote` (`onlineWork`) and `vacation` (`vacation`, DB column added in
  schema v3). Remote and vacation days are **added manually** (never clocked
  through the app) and have a zero bonus. A **remote day is a regular shift of
  exactly 8h** (starts at `AppConstants.remoteDayStart`, 09:00) that skips the
  overtime and early-leave rules, so it counts as 8h worked; a vacation day
  has no clock times. A day can't be both remote and vacation.
- Manual logs are made in the calendar's add/edit popup (`LogEditorPopup`) and
  built with `LogEntry.manual`. Normal entries need both times (leave after
  enter) and get a computed bonus. A day that already has a log can't get
  another.
- Adding, editing and deleting single logs happens **only** in that popup.
  Deleting many at once is the calendar menu's **Delete logs…** (a date range;
  see `docs/calendar.md`). Deleting a log gives its bonus time (or a bank-paid
  vacation's −8h) back to the bank automatically, since the balance is summed
  from the logs.
- Day rules live in `domain/logs/day_rules.dart`.

## Time bank

- The balance is the **starting balance** (one number, table `TimeBank`,
  default 0) plus the sum of every log's `bonusTime` (`bankBalance` in
  `domain/stats/ledger_stats.dart`, `CalendarState.bankBalance`). Bonus adds,
  leaving early subtracts. The balance may go negative and can always be taken
  from.
- A vacation with **"Use time from bank"** is stored with a bonus of −8h
  (`LogEntry.usedBank`, no extra DB column), shows "Used time from bank" under
  "Vacation" in the agenda, and takes a full day from the bank.
- **Adjusting the bank:** `AdjustBankUseCase(wantedBalance)` sets the starting
  balance to `wanted − Σ bonuses`, i.e. adds or subtracts exactly the
  difference; logs are never touched, and later logs add on top. Reached from
  the "Adjust bonus balance" row in Settings.
- "Delete all logs" empties the logs but keeps the starting balance.

## Counters (calculated, never stored)

All in `domain/stats/ledger_stats.dart`; `now` is always passed in.

- **Vacation left** = the yearly allowance (setting "Vacation days per year",
  `UserSettings.annualVacationDays`, default 22, 1–60) minus the vacation logs
  dated that calendar year. A bank-paid vacation does **not** use one of the
  days. A new allowance applies to the current year at once (never below 0).
- **Remote left** = the weekly allowance (setting "Remote days per week",
  `UserSettings.remoteDaysPerWeek`, default 1, 0–7; 0 = no remote days) minus
  the remote logs dated in the week (Sunday–Saturday). Nothing stops the user
  from logging more remote days than the allowance; it only moves the counter.
- The year and the week are windows: January 1 gives the vacation days again,
  Sunday gives the remote days again, nothing carries over.
- `totalBonusEarned` (sum of positive bonuses) is for a future Progress tab.

## Database schema

- Latest **release** is v3. v4 and v5 are unreleased, so new settings columns
  go into the v5 step (`_v5SettingsColumns` in `database_helper.dart`).
- v4 only added the `TimeBank` table: older databases open with every row
  intact and a starting balance of 0, so the bank total never moves. `onOpen`
  re-creates the table if a v4 database lacks it.
- v5 added `UserSettings.annual_vacation_days` (22), `remote_days_per_week`
  (1), `alarm_sound_enabled` (0) and `theme_mode` (`'dark'`). Older databases
  get the defaults, every other setting untouched. `onOpen` adds any column a
  v5 database made earlier in development lacks.

## Clock lifecycle (`ClockBloc`)

- **Clock in** starts a session and schedules alerts for shift end (T + 8h).
  If the day already has a log, `ClockIdle.conflictingLog` is set and the
  screen asks first (`ClockInRequested(confirmedReplace: true)` after yes).
- **During the shift** a timer counts down. The user can edit `clockedInAt`;
  the end time is recalculated and all pending alerts are rescheduled.
- **At shift end** the home scene shows the "End shift" sign with a countdown
  to the next alert, and alerts repeat every `alarmDelayMinutes` indefinitely
  until the user clocks out.

## Alerts

Alarm sound and notifications are decoupled:

- The **alarm toggle** (the Alarm button of the home scene's top bar and the
  "Alarm sound" switch in Settings; one setting) controls only the loud
  hardware alarm (`alarm` package).
- Notifications (`flutter_local_notifications`) are **always** scheduled and
  wake the screen. Toggle on → paired with the alarm; off → a silent
  notification.
- **"Stop alarm"** silences the current ring but keeps the user clocked in;
  the countdown to the next repeat continues and the sign becomes "End shift".
- The loop survives app kills because the next few repeats are always set
  ahead (`ClockBloc.scheduleNextAlarm`), not scheduled when one fires: no Dart
  runs when the app is dead. Repeat k rings at shift end + k × delay and always
  uses the slot `repeatPoolId[(k - 1) % pool size]`, so scheduling again (app
  start, resume, an alert firing, toggling the alarm) replaces instead of
  duplicating. Opening the app tops the window up again. Only a Settings →
  Force stop breaks the loop: Android cancels the app's alarms until it is
  opened.
- The active session and alarm toggle are persisted in SQLite, so reopening
  the app resumes the countdown and re-syncs alarms.

## Entities

- `ActiveSession`: `clockedInAt`, `nextAlarmIn`, `alarmEnabled`.
- `LogEntry`: date, bonus time, clock in/out, `userEdited`, `onlineWork`,
  `vacation`.
- `ClockOutResult`: the ended session and whether it was `saved`.
- `UserSettings`: accent color, clock format (12/24h), `alarmDelayMinutes`,
  `annualVacationDays`, `remoteDaysPerWeek`, `themeMode` (`AppThemeMode`).

## Known gaps

- Hours totals: `LogsBloc` sums hours from clock times, so a remote day counts
  as its 8h but a vacation day counts as 0h. Undecided whether vacation should
  count toward weekly/monthly totals.
