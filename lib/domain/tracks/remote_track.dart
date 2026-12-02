import '../../core/constants/app_constants.dart';

class RemoteStatus {
  final int daysAvailable;

  final int daysLeft;

  const RemoteStatus({required this.daysAvailable, required this.daysLeft});

  factory RemoteStatus.fromTaken({
    required int takenDays,
    int weeklyDays = AppConstants.remoteDaysPerWeek,
  }) =>
      RemoteStatus(
        daysAvailable: weeklyDays,
        daysLeft: (weeklyDays - takenDays).clamp(0, weeklyDays),
      );

  bool get available => daysLeft > 0;

  /// With no remote days at all the comet sits at the end.
  double get progress => daysAvailable <= 0
      ? 1
      : (1 - daysLeft / daysAvailable).clamp(0.0, 1.0);
}

DateTime startOfWeekSunday(DateTime day) {
  // Sunday is 7, so % 7 gives 0.
  return DateTime(day.year, day.month, day.day - day.weekday % 7);
}

RemoteStatus remoteStatus({
  required Iterable<DateTime> remoteDays,
  required DateTime now,
  int weeklyDays = AppConstants.remoteDaysPerWeek,
}) {
  final weekStart = startOfWeekSunday(now);
  final nextWeekStart =
      DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  final taken = remoteDays.where((d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(weekStart) && day.isBefore(nextWeekStart);
  }).length;
  return RemoteStatus.fromTaken(takenDays: taken, weeklyDays: weeklyDays);
}
