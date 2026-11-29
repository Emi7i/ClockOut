import '../../core/constants/constants.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/entities/clock_out_result.dart';
import '../../domain/entities/log_entry.dart';
import '../../domain/logs/day_rules.dart' as day_rules;
import '../../domain/repositories/active_session_repository.dart';
import '../datasources/database_manager.dart';
import '../dtos/log_dto.dart';
import '../mappers/active_session_mapper.dart';
import '../mappers/log_mapper.dart';
import '../datasources/local/database_helper.dart';

class ActiveSessionRepositoryImpl implements ActiveSessionRepository {
  final DatabaseManager _dbManager;

  ActiveSessionRepositoryImpl(this._dbManager);

  @override
  Future<ActiveSession?> getActiveSession() async {
    final dto = await _dbManager.getActiveSession();
    return dto != null ? ActiveSessionMapper.toEntity(dto) : null;
  }

  @override
  Future<ActiveSession> clockIn({bool alarmEnabled = false}) async {
    final session = ActiveSession(
      clockedInAt: DateTime.now(),
      alarmEnabled: alarmEnabled,
    );
    await _dbManager.setActiveSession(ActiveSessionMapper.toDto(session));
    return session;
  }

  @override
  Future<ClockOutResult> clockOut() async {
    final activeSession = await getActiveSession();
    if (activeSession == null) {
      throw Exception('No active session to clock out from.');
    }

    final now = DateTime.now();
    // A shift this short is a mistake: end it without leaving a log.
    final saved = !day_rules.isWithinGracePeriod(
      clockedInAt: activeSession.clockedInAt,
      clockedOutAt: now,
    );

    final db = await _dbManager.database;
    await db.transaction((txn) async {
      if (saved) {
        final logEntry = LogEntry(
          date: activeSession.clockedInAt,
          bonusTime: LogEntry.computeBonusTime(
            clockedInAt: activeSession.clockedInAt,
            clockedOutAt: now,
            shiftDuration: AppConstants.shiftDuration,
          ),
          userEdited: false,
          clockedInTime: activeSession.clockedInAt,
          clockedOutTime: now,
          onlineWork: false,
        );

        // One entry per day: the new session replaces whatever the day had.
        final rows = await txn.query(DatabaseHelper.tableLogs);
        for (final row in rows) {
          final existing = LogMapper.toEntity(LogDto.fromMap(row));
          if (day_rules.isSameDay(existing.date, logEntry.date)) {
            await txn.delete(
              DatabaseHelper.tableLogs,
              where: '${DatabaseHelper.colLogId} = ?',
              whereArgs: [existing.id],
            );
          }
        }
        await txn.insert(
            DatabaseHelper.tableLogs, LogMapper.toDto(logEntry).toMap());
      }
      await txn.delete(DatabaseHelper.tableActiveSession);
    });

    return ClockOutResult(session: activeSession, saved: saved);
  }

  @override
  Future<LogEntry?> logOnDay(DateTime day) async {
    final logs = (await _dbManager.getAllLogs()).map(LogMapper.toEntity);
    return day_rules.logOnDay(logs, day);
  }

  @override
  Future<void> updateActiveSession(ActiveSession session) async {
    await _dbManager.setActiveSession(ActiveSessionMapper.toDto(session));
  }

  @override
  Future<void> setAlarmSound({required bool enabled}) async {
    final activeSession = await getActiveSession();
    if (activeSession != null) {
      final updated = activeSession.copyWith(alarmEnabled: enabled);
      await _dbManager.setActiveSession(ActiveSessionMapper.toDto(updated));
    }
  }

  @override
  Future<void> updateActiveClockInTime(DateTime newTime) async {
    final activeSession = await getActiveSession();
    if (activeSession != null) {
      final updated = activeSession.copyWith(clockedInAt: newTime);
      await _dbManager.setActiveSession(ActiveSessionMapper.toDto(updated));
    }
  }
}
