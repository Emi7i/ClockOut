# Settings (`features/settings/`)

Layout follows the Figma "Settings screen mock" (`118:646`); only the section
names and card styling are real, each card keeps its own label and icon.
Dimensions are `AppDimensions.setting*`, scaled by the screen's width (widgets
take a `scale`).

## Structure

- Four sections, each `SettingsSectionHeader` + cards (`SettingsScreen._section`):
  - `> ui`: accent colour, clock format, theme
  - `> shift timer`: time delay, alarm sound
  - `> work rules`: adjust bonus balance, vacation days, remote days
  - `> other`: fix delayed alerts, delete all logs
- A new setting goes under the section it belongs to as a `SettingsRow`; a new
  section is another `_section` call.
- No bottom nav bar. `SettingsScreen(onBack:, alarmSoundEnabled:,
  onAlarmSoundChanged:)`; the last two come from `AppShell` because
  `features/settings` may not import the clock's bloc.
- Settings is a flag in `AppShell`, not a route, so `AppShell` wraps it in a
  `PopScope`: the system back gesture closes Settings instead of leaving the app.
- Section heading: the name's text sits in an `OverflowBox` because Iceland's
  line is taller than the heading band and a `Text` in a shorter box clips
  itself. The line under it is a gradient drawn in code, not an image.
- Header "<" is typed text (Iceland), lifted slightly because Iceland draws it
  low. `GlassIcon.back` is unused for now. Title is white, not the accent.

## Settings and how they persist

- `SettingsBloc` writes the **whole** settings row through one `_save`. A new
  setting must be added there and to `SettingsLoaded`, or the next change of
  another setting would reset it.
- **Theme** (`SettingsDropdownRow<T>`): `AppThemeMode` (`dark` default, anything
  unknown reads as dark) in `UserSettings.themeMode`, event `ThemeModeChanged`,
  column `UserSettings.theme_mode` (schema v5). **Light applies to the Calendar
  and Settings only**: `AppShell._Themed` wraps them in `ScreenTheme`, which
  provides a light Material theme (with dark text, so stock widgets such as the
  date pickers are readable) plus `AppPalette.light`. Those screens read
  colours with `AppPalette.of(context)`; the calendar uses the light cat art
  (`CatAssets.themed`).
- **Alarm sound** is the **same setting as the home scene's Alarm button**,
  remembered across restarts in its own column `UserSettings.alarm_sound_enabled`
  (default off), via `UserSettingsRepository.getAlarmSoundEnabled` /
  `setAlarmSoundEnabled`. It is deliberately **not** in `UserSettings` /
  `UserSettingsDto`: `SettingsBloc` writes the whole row from what it loaded, so
  a copy there would be put back stale by the next change of any other setting.
  `ClockBloc` owns it: the button and the switch both send `AlarmToggled`,
  which writes the column, the running shift's flag, and reschedules
  notifications. The app opens on the saved value (unreadable = off).
- **Adjust bonus balance**: tapping first opens a warning dialog, only Continue
  opens the editor (`SettingsScreen._adjustBonusBalance`; nothing happens while
  the balance is still being read). The dialog sets the balance the user WANTS
  (`AdjustBankUseCase`): Bonus / Overdrawn switch plus Hours and Minutes boxes
  (digits only; minutes may pass 59; an empty box is 0) with a live preview.
  Setting with nothing changed writes nothing. `BankBalanceCubit` holds the
  balance; `AppShell` creates it around Settings with **`lazy: false`** (a lazy
  cubit would still be reading the balance on the first tap) and hands it to
  the dialog, because a dialog is a sibling route of `AppShell` and cannot read
  it from its own context. The home scene re-reads the bank every time it
  opens.
- **Vacation days per year** / **Remote days per week**: one `DayCountEditor`
  (− / + and a slider) with limits `AppConstants.min/maxAnnualVacationDays`
  (1–60) and `min/maxRemoteDaysPerWeek` (0–7). Set sends `VacationDaysChanged` /
  `RemoteDaysChanged`; `SettingsBloc` clamps and saves. `NightStatsCubit` reads
  both on every refresh.
- **Fix delayed alerts** asks for notifications, exact alarms and exemption
  from battery optimisation (`REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`, the usual
  cause of late alerts), and always answers with a snackbar, because when all
  is already granted the system shows nothing.

## Dialogs

Accent colour, alarm delay, vacation days, remote days, bonus balance and
delete all logs all use `SettingsDialog` (grey Cancel, accent confirm, `negative`
for delete; the confirm label turns dark on a pale accent).

The accent picker's built-in hex label is switched off (`labelTypes: []`) and the
hex code is plain text: `flutter_colorpicker` is built on
`package:flutter/material.dart`, whose dropdown cannot find its `Material` under
`material_ui` (it throws in debug builds).
