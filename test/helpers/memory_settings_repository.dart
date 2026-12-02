import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/domain/use_cases/get_day_allowances_use_case.dart';

/// The user's settings, in memory: a stand-in for the database.
class MemorySettingsRepository implements UserSettingsRepository {
  UserSettings settings;

  /// Kept apart from [settings], as in the real repository.
  bool alarmSoundEnabled = false;

  MemorySettingsRepository({
    int annualVacationDays = 22,
    int remoteDaysPerWeek = 1,
  }) : settings = UserSettings(
          accentColorHex: 0xFF4CAF50,
          is12HourFormat: false,
          alarmDelayMinutes: 30,
          annualVacationDays: annualVacationDays,
          remoteDaysPerWeek: remoteDaysPerWeek,
        );

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> updateSettings(UserSettings updated) async =>
      settings = updated;

  @override
  Future<bool> getAlarmSoundEnabled() async => alarmSoundEnabled;

  @override
  Future<void> setAlarmSoundEnabled(bool enabled) async =>
      alarmSoundEnabled = enabled;
}

/// A [GetDayAllowancesUseCase] over settings that were never changed (22
/// vacation days a year, 1 remote day a week).
GetDayAllowancesUseCase defaultDayAllowances() =>
    GetDayAllowancesUseCase(MemorySettingsRepository());
