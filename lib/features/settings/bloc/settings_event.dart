part of 'settings_bloc.dart';

sealed class SettingsEvent {
  const SettingsEvent();
}

final class SettingsStarted extends SettingsEvent {
  const SettingsStarted();
}

final class AccentColorChanged extends SettingsEvent {
  final Color color;
  const AccentColorChanged(this.color);
}

final class ClockFormatToggled extends SettingsEvent {
  const ClockFormatToggled();
}

final class TimeDelayChanged extends SettingsEvent {
  final int minutes;
  const TimeDelayChanged(this.minutes);
}

final class VacationDaysChanged extends SettingsEvent {
  final int days;
  const VacationDaysChanged(this.days);
}

final class RemoteDaysChanged extends SettingsEvent {
  final int days;
  const RemoteDaysChanged(this.days);
}

/// Wipes every log; the starting balance stays.
final class AllLogsDeleteRequested extends SettingsEvent {
  const AllLogsDeleteRequested();
}

final class ThemeModeChanged extends SettingsEvent {
  final AppThemeMode mode;
  const ThemeModeChanged(this.mode);
}
