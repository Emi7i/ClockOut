import '../../core/constants/app_constants.dart';
import '../entities/log_entry.dart';
import '../tracks/remote_track.dart';
import '../tracks/vacation_track.dart';

/// ─────────────────────────────────────────────────────────────
///  LEDGER STATS
///  Everything the app shows about vacation, remote days and bonus is
///  CALCULATED from the logs, never stored. Each function takes `now`, so
///  the year and the week are windows that simply move on: January 1 gives
///  the vacation days back, Sunday gives the remote days back, and nothing
///  carries over.
/// ─────────────────────────────────────────────────────────────

/// The time bank: the [startingBalance] plus every log's bonus (early leaves
/// and bank-paid vacations count as negative). Can be negative.
Duration bankBalance(Iterable<LogEntry> logs,
        {Duration startingBalance = Duration.zero}) =>
    startingBalance + LogEntry.bankBalance(logs);

/// Vacation days taken in the calendar year of [now]: the vacation logs dated
/// in that year, except the ones paid from the time bank (those cost bank
/// hours instead of a day of the yearly allowance).
int vacationDaysTaken(Iterable<LogEntry> logs, {required DateTime now}) => logs
    .where((l) => l.vacation && !l.usedBank && l.date.year == now.year)
    .length;

/// The vacation track for the year of [now]: the yearly allowance
/// ([annualDays], the user's setting) minus the days taken.
VacationStatus vacationStatusOf(Iterable<LogEntry> logs,
        {required DateTime now,
        int annualDays = AppConstants.annualVacationDays}) =>
    vacationStatus(
        takenDays: vacationDaysTaken(logs, now: now), annualDays: annualDays);

/// Remote days taken in the week (Sunday to Saturday) of [now].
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

/// The remote track for the week of [now]: the weekly allowance
/// ([weeklyDays], the user's setting) minus the remote logs dated in the week.
RemoteStatus remoteStatusOf(Iterable<LogEntry> logs,
        {required DateTime now,
        int weeklyDays = AppConstants.remoteDaysPerWeek}) =>
    RemoteStatus.fromTaken(
        takenDays: remoteDaysTaken(logs, now: now), weeklyDays: weeklyDays);

/// All the bonus hours ever earned: the positive day bonuses only (leaving
/// early and bank-paid vacations don't reduce it). For the Progress tab, not
/// the Night screen.
Duration totalBonusEarned(Iterable<LogEntry> logs) => logs
    .where((l) => l.bonusTime > Duration.zero)
    .fold(Duration.zero, (sum, l) => sum + l.bonusTime);
