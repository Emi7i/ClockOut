import '../repositories/user_settings_repository.dart';

/// Reads how many vacation days the user gets each calendar year (a setting).
class GetAnnualVacationDaysUseCase {
  final UserSettingsRepository _repository;

  const GetAnnualVacationDaysUseCase(this._repository);

  Future<int> call() async => (await _repository.getSettings()).annualVacationDays;
}
