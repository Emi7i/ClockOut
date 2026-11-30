import 'package:clock_app/domain/entities/user_settings.dart';
import 'package:clock_app/domain/repositories/user_settings_repository.dart';
import 'package:clock_app/domain/use_cases/get_annual_vacation_days_use_case.dart';

/// The user's settings, in memory: a stand-in for the database.
class MemorySettingsRepository implements UserSettingsRepository {
  UserSettings settings;

  MemorySettingsRepository({int annualVacationDays = 22})
      : settings = UserSettings(
          accentColorHex: 0xFF4CAF50,
          is12HourFormat: false,
          alarmDelayMinutes: 30,
          annualVacationDays: annualVacationDays,
        );

  @override
  Future<UserSettings> getSettings() async => settings;

  @override
  Future<void> updateSettings(UserSettings updated) async =>
      settings = updated;
}

/// A [GetAnnualVacationDaysUseCase] over settings that were never changed
/// (22 days a year).
GetAnnualVacationDaysUseCase defaultAnnualVacationDays() =>
    GetAnnualVacationDaysUseCase(MemorySettingsRepository());
