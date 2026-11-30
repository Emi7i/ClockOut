import '../../core/constants/app_constants.dart';
import 'app_theme_mode.dart';

class UserSettings {
  final int accentColorHex;

  final bool is12HourFormat;

  final int alarmDelayMinutes;

  /// Most recent first; capped by SettingsBloc.
  final List<int> recentAccentColors;

  final int annualVacationDays;

  final int remoteDaysPerWeek;

  final AppThemeMode themeMode;

  const UserSettings({
    required this.accentColorHex,
    required this.is12HourFormat,
    required this.alarmDelayMinutes,
    this.recentAccentColors = const [],
    this.annualVacationDays = AppConstants.annualVacationDays,
    this.remoteDaysPerWeek = AppConstants.remoteDaysPerWeek,
    this.themeMode = AppThemeMode.dark,
  });

  UserSettings copyWith({
    int? accentColorHex,
    bool? is12HourFormat,
    int? alarmDelayMinutes,
    List<int>? recentAccentColors,
    int? annualVacationDays,
    int? remoteDaysPerWeek,
    AppThemeMode? themeMode,
  }) {
    return UserSettings(
      accentColorHex: accentColorHex ?? this.accentColorHex,
      is12HourFormat: is12HourFormat ?? this.is12HourFormat,
      alarmDelayMinutes: alarmDelayMinutes ?? this.alarmDelayMinutes,
      recentAccentColors: recentAccentColors ?? this.recentAccentColors,
      annualVacationDays: annualVacationDays ?? this.annualVacationDays,
      remoteDaysPerWeek: remoteDaysPerWeek ?? this.remoteDaysPerWeek,
      themeMode: themeMode ?? this.themeMode,
    );
  }
}
