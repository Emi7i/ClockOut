import '../repositories/user_settings_repository.dart';

class DayAllowances {
  final int vacationDaysPerYear;
  final int remoteDaysPerWeek;

  const DayAllowances({
    required this.vacationDaysPerYear,
    required this.remoteDaysPerWeek,
  });
}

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
