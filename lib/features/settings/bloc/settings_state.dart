part of 'settings_bloc.dart';

sealed class SettingsState {
  const SettingsState();
}

final class SettingsLoading extends SettingsState {
  const SettingsLoading();
}

final class SettingsLoaded extends SettingsState {
  final Color accentColor;

  final bool is12HourFormat;

  final int alarmDelayMinutes;

  final List<Color> recentColors;

  final int annualVacationDays;

  final int remoteDaysPerWeek;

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

  factory SettingsLoaded.fromSettings(UserSettings settings) {
    return SettingsLoaded(
      accentColor: Color(settings.accentColorHex),
      is12HourFormat: settings.is12HourFormat,
      alarmDelayMinutes: settings.alarmDelayMinutes,
      recentColors: settings.recentAccentColors.map(Color.new).toList(),
      annualVacationDays: settings.annualVacationDays,
      remoteDaysPerWeek: settings.remoteDaysPerWeek,
      themeMode: settings.themeMode,
    );
  }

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
