part of 'settings_bloc.dart';

sealed class SettingsState {
  const SettingsState();
}

final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

final class SettingsLoaded extends SettingsState {
  /// Currently selected accent colour.
  final Color accentColor;

  /// true = 12-hour clock, false = 24-hour clock.
  final bool is12HourFormat;

  /// Alarm delay increment in minutes (e.g. 15).
  final int alarmDelayMinutes;

  /// Last few distinct accent colours picked, most recent first.
  final List<Color> recentColors;

  /// Vacation days a year.
  final int annualVacationDays;

  /// Remote days a week.
  final int remoteDaysPerWeek;

  /// The theme picked in Settings.
  final AppThemeMode themeMode;

  const SettingsLoaded({
    required this.accentColor,
    required this.is12HourFormat,
    required this.alarmDelayMinutes,
    this.recentColors = const [],
    this.annualVacationDays = AppConstants.annualVacationDays,
    this.remoteDaysPerWeek = AppConstants.remoteDaysPerWeek,
    this.themeMode = AppThemeMode.dark,
  });

  SettingsLoaded copyWith({
    Color? accentColor,
    bool? is12HourFormat,
    int? alarmDelayMinutes,
    List<Color>? recentColors,
    int? annualVacationDays,
    int? remoteDaysPerWeek,
    AppThemeMode? themeMode,
  }) {
    return SettingsLoaded(
      accentColor: accentColor ?? this.accentColor,
      is12HourFormat: is12HourFormat ?? this.is12HourFormat,
      alarmDelayMinutes: alarmDelayMinutes ?? this.alarmDelayMinutes,
      recentColors: recentColors ?? this.recentColors,
      annualVacationDays: annualVacationDays ?? this.annualVacationDays,
      remoteDaysPerWeek: remoteDaysPerWeek ?? this.remoteDaysPerWeek,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}

final class SettingsError extends SettingsState {
  final String message;
  const SettingsError(this.message);
}
