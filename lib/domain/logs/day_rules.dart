import '../../core/constants/app_constants.dart';
import '../entities/log_entry.dart';

/// Rules for turning clock-ins into one log entry per day.

/// True when [a] and [b] fall on the same calendar day (time of day ignored).
bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// The log recorded for [day], or null when the day has none. There should
/// only ever be one; if several slipped in, the first is returned.
LogEntry? logOnDay(Iterable<LogEntry> logs, DateTime day) {
  for (final log in logs) {
    if (isSameDay(log.date, day)) return log;
  }
  return null;
}

/// True when a session that ran from [clockedInAt] to [clockedOutAt] was so
/// short that it should not be recorded: strictly less than [gracePeriod]
bool isWithinGracePeriod({
  required DateTime clockedInAt,
  required DateTime clockedOutAt,
  Duration gracePeriod = AppConstants.clockOutGracePeriod,
}) =>
    clockedOutAt.difference(clockedInAt) < gracePeriod;
