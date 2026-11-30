import '../../../core/utils/date_formatter.dart';
import '../../../domain/entities/log_entry.dart';

String logSummary(LogEntry log, {required bool is12Hour}) {
  switch (log.type) {
    case LogType.remote:
      return 'Remote work';
    case LogType.vacation:
      return 'Vacation';
    case LogType.normal:
      final inAt = log.clockedInTime;
      final outAt = log.clockedOutTime;
      if (inAt == null || outAt == null) return 'A logged day';
      final from = DateFormatter.clockTime(inAt, is12Hour: is12Hour);
      final to = DateFormatter.clockTime(outAt, is12Hour: is12Hour);
      return 'Worked $from – $to (${log.offsetLabel})';
  }
}
