import '../repositories/user_settings_repository.dart';

/// How many days off the user gets: vacation days a calendar year and remote
/// days a week. Both are settings; the Night stats count against them.
class DayAllowances {
  final int vacationDaysPerYear;
  final int remoteDaysPerWeek;

  const DayAllowances({
    required this.vacationDaysPerYear,
    required this.remoteDaysPerWeek,
  });
}

/// Reads the user's [DayAllowances] from their settings.
class GetDayAllowancesUseCase {
  final UserSettingsRepository _repository;

  const GetDayAllowancesUseCase(this._repository);

  Future<DayAllowances> call() async {
    final settings = await _repository.getSettings();
    return DayAllowances(
      vacationDaysPerYear: settings.annualVacationDays,
      remoteDaysPerWeek: settings.remoteDaysPerWeek,
    );
  }
}
