import '../../core/constants/app_constants.dart';

/// ─────────────────────────────────────────────────────────────
///  USER SETTINGS DTO
///  Data Transfer Object for the UserSettings table in SQLite.
/// ─────────────────────────────────────────────────────────────
class UserSettingsDto {
  final int? id;
  final String? accentColor;
  final String? clockFormat;
  final int timeDelay;
  final String? recentColors;
  final int annualVacationDays;
  final int remoteDaysPerWeek;

  /// The saved name of the theme ("dark" / "light").
  final String themeMode;

  const UserSettingsDto({
    this.id,
    this.accentColor,
    this.clockFormat,
    required this.timeDelay,
    this.recentColors,
    this.annualVacationDays = AppConstants.annualVacationDays,
    this.remoteDaysPerWeek = AppConstants.remoteDaysPerWeek,
    this.themeMode = 'dark',
  });

  factory UserSettingsDto.fromMap(Map<String, dynamic> map) {
    return UserSettingsDto(
      id: map['settings_id'] as int?,
      accentColor: map['accent_color'] as String?,
      clockFormat: map['clock_format'] as String?,
      timeDelay: map['time_delay'] as int,
      recentColors: map['recent_colors'] as String?,
      annualVacationDays: (map['annual_vacation_days'] as int?) ??
          AppConstants.annualVacationDays,
      remoteDaysPerWeek: (map['remote_days_per_week'] as int?) ??
          AppConstants.remoteDaysPerWeek,
      themeMode: (map['theme_mode'] as String?) ?? 'dark',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'settings_id': id,
      'accent_color': accentColor,
      'clock_format': clockFormat,
      'time_delay': timeDelay,
      'recent_colors': recentColors,
      'annual_vacation_days': annualVacationDays,
      'remote_days_per_week': remoteDaysPerWeek,
      'theme_mode': themeMode,
    };
  }
}
