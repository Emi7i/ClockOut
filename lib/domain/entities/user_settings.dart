import '../../core/constants/app_constants.dart';

/// ─────────────────────────────────────────────────────────────
///  USER SETTINGS  –  Domain Entity
///  Pure Dart: No dependencies on Flutter UI (like Color).
/// ─────────────────────────────────────────────────────────────
class UserSettings {
  /// Hex value of the accent color (e.g., 0xFF4CAF50).
  final int accentColorHex;

  /// true = 12-hour clock, false = 24-hour clock.
  final bool is12HourFormat;

  /// Alarm delay increment in minutes.
  final int alarmDelayMinutes;

  /// Hex values of the last few distinct accent colors picked, most
  /// recent first. Capped by whoever writes it (see SettingsBloc).
  final List<int> recentAccentColors;

  /// Vacation days the user gets each calendar year (the Night "Vacation days:
  /// left/total" total).
  final int annualVacationDays;

  const UserSettings({
    required this.accentColorHex,
    required this.is12HourFormat,
    required this.alarmDelayMinutes,
    this.recentAccentColors = const [],
    this.annualVacationDays = AppConstants.annualVacationDays,
  });

  UserSettings copyWith({
    int? accentColorHex,
    bool? is12HourFormat,
    int? alarmDelayMinutes,
    List<int>? recentAccentColors,
    int? annualVacationDays,
  }) {
    return UserSettings(
      accentColorHex: accentColorHex ?? this.accentColorHex,
      is12HourFormat: is12HourFormat ?? this.is12HourFormat,
      alarmDelayMinutes: alarmDelayMinutes ?? this.alarmDelayMinutes,
      recentAccentColors: recentAccentColors ?? this.recentAccentColors,
      annualVacationDays: annualVacationDays ?? this.annualVacationDays,
    );
  }
}
