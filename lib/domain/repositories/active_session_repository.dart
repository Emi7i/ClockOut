import '../entities/active_session.dart';
import '../entities/clock_out_result.dart';
import '../entities/log_entry.dart';

abstract interface class ActiveSessionRepository {
  /// Static factory to build the implementation.
  /// Must be initialized in main() and background entry points.
  static late ActiveSessionRepository Function() build;

  Future<ActiveSession?> getActiveSession();

  Future<ActiveSession> clockIn({bool alarmEnabled = false});

  /// Replaces any log already on that day, unless inside the grace period.
  Future<ClockOutResult> clockOut();

  Future<LogEntry?> logOnDay(DateTime day);

  Future<void> updateActiveSession(ActiveSession session);

  Future<void> setAlarmSound({required bool enabled});

  Future<void> updateActiveClockInTime(DateTime newTime);
}
