part of 'settings_bloc.dart';

sealed class SettingsEvent {
  const SettingsEvent();
}

/// Screen opened – load current settings.
final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

/// User picked a new accent colour.
final class AccentColorChanged extends SettingsEvent {
  final Color color;
  const AccentColorChanged(this.color);
}

/// User toggled 12h / 24h clock format.
final class ClockFormatToggled extends SettingsEvent {
  const ClockFormatToggled();
}

/// User changed the alarm delay increment (minutes).
final class TimeDelayChanged extends SettingsEvent {
  final int minutes;
  const TimeDelayChanged(this.minutes);
}

/// User changed how many vacation days a year they get.
final class VacationDaysChanged extends SettingsEvent {
  final int days;
  const VacationDaysChanged(this.days);
}

/// User changed how many remote days a week they get.
final class RemoteDaysChanged extends SettingsEvent {
  final int days;
  const RemoteDaysChanged(this.days);
}

/// User picked a theme (Light / Dark) from the dropdown.
final class ThemeModeChanged extends SettingsEvent {
  final AppThemeMode mode;
  const ThemeModeChanged(this.mode);
}
