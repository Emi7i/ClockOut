import '../../core/constants/app_constants.dart';
import '../entities/log_entry.dart';
import '../tracks/remote_track.dart';
import '../tracks/vacation_track.dart';

Duration bankBalance(Iterable<LogEntry> logs,
        {Duration startingBalance = Duration.zero}) =>
    startingBalance + LogEntry.bankBalance(logs);

/// Bank-paid vacations don't count; they cost bank hours instead.
int vacationDaysTaken(Iterable<LogEntry> logs, {required DateTime now}) => logs
    .where((l) => l.vacation && !l.usedBank && l.date.year == now.year)
    .length;

VacationStatus vacationStatusOf(Iterable<LogEntry> logs,
        {required DateTime now,
        int annualDays = AppConstants.annualVacationDays}) =>
    vacationStatus(
        takenDays: vacationDaysTaken(logs, now: now), annualDays: annualDays);

int remoteDaysTaken(Iterable<LogEntry> logs, {required DateTime now}) {
  final weekStart = startOfWeekSunday(now);
  final nextWeekStart =
      DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  return logs.where((l) {
    final day = DateTime(l.date.year, l.date.month, l.date.day);
    return l.onlineWork &&
        !day.isBefore(weekStart) &&
        day.isBefore(nextWeekStart);
  }).length;
}

RemoteStatus remoteStatusOf(Iterable<LogEntry> logs,
        {required DateTime now,
        int weeklyDays = AppConstants.remoteDaysPerWeek}) =>
    RemoteStatus.fromTaken(
        takenDays: remoteDaysTaken(logs, now: now), weeklyDays: weeklyDays);

/// For the Progress tab.
Duration totalBonusEarned(Iterable<LogEntry> logs) => logs
    .where((l) => l.bonusTime > Duration.zero)
    .fold(Duration.zero, (sum, l) => sum + l.bonusTime);
