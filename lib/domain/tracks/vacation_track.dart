import '../../core/constants/app_constants.dart';

class VacationStatus {
  final int daysAvailable;

  final int daysLeft;

  const VacationStatus({required this.daysAvailable, required this.daysLeft});

  double get progress => daysAvailable <= 0
      ? 1
      : (1 - daysLeft / daysAvailable).clamp(0.0, 1.0);
}

VacationStatus vacationStatus({
  required int takenDays,
  int annualDays = AppConstants.annualVacationDays,
}) {
  final left = (annualDays - takenDays).clamp(0, annualDays);
  return VacationStatus(daysAvailable: annualDays, daysLeft: left);
}
