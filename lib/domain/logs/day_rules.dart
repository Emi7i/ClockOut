import '../../core/constants/app_constants.dart';
import '../entities/log_entry.dart';

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// If several slipped in for one day, the first wins.
LogEntry? logOnDay(Iterable<LogEntry> logs, DateTime day) {
  for (final log in logs) {
    if (isSameDay(log.date, day)) return log;
  }
  return null;
}

/// Strictly less than [gracePeriod].
bool isWithinGracePeriod({
  required DateTime clockedInAt,
  required DateTime clockedOutAt,
  Duration gracePeriod = AppConstants.clockOutGracePeriod,
}) =>
    clockedOutAt.difference(clockedInAt) < gracePeriod;
