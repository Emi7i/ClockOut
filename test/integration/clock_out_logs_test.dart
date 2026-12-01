import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/active_session_repository_impl.dart';
import 'package:clock_app/data/repositories/log_repository_impl.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Clocking out writes the calendar's log: one entry per day, and nothing at
/// all for a shift inside the grace period.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseManager dbManager;
  late ActiveSessionRepositoryImpl sessions;
  late LogRepositoryImpl logs;

  setUp(() {
    DatabaseHelper.reset();
    DatabaseHelper.setTestDbName(inMemoryDatabasePath);
    dbManager = DatabaseManager();
    sessions = ActiveSessionRepositoryImpl(dbManager);
    logs = LogRepositoryImpl(dbManager);
  });

  tearDown(() async {
    await dbManager.close();
    DatabaseHelper.reset();
  });

  /// Starts a shift that began [ago] ago.
  Future<DateTime> startShift(Duration ago) async {
    await sessions.clockIn();
    final inAt = DateTime.now().subtract(ago);
    await sessions.updateActiveClockInTime(inAt);
    return inAt;
  }

  Future<void> addRemoteDay(DateTime day) => logs.addLog(LogEntry.manual(
        type: LogType.remote,
        day: day,
        shiftDuration: AppConstants.shiftDuration,
      ));

  group('grace period', () {
    test('an instant clock-out writes nothing but still ends the session',
        () async {
      await sessions.clockIn();
      final result = await sessions.clockOut();

      expect(result.saved, isFalse);
      expect(await sessions.getActiveSession(), isNull);
      expect(await logs.getLogs(), isEmpty);
    });

    test('just under 10 minutes writes nothing', () async {
      await startShift(const Duration(minutes: 9, seconds: 50));
      final result = await sessions.clockOut();

      expect(result.saved, isFalse);
      expect(await logs.getLogs(), isEmpty);
    });

    test('10 minutes is kept', () async {
      await startShift(const Duration(minutes: 10));
      final result = await sessions.clockOut();

      expect(result.saved, isTrue);
      expect(await logs.getLogs(), hasLength(1));
    });

    test('a normal shift is written with its times', () async {
      final inAt = await startShift(const Duration(hours: 3));
      final result = await sessions.clockOut();

      expect(result.saved, isTrue);
      final all = await logs.getLogs();
      expect(all, hasLength(1));
      expect(all.single.clockedInTime, inAt);
      expect(all.single.clockedOutTime, isNotNull);
      expect(all.single.type, LogType.normal);
    });

    test('ending early takes the missing time off the bonus bank', () async {
      // 3 h of an 8 h shift: 5 h short (a minute less, as the seconds that
      // passed since clock-in are not rounded up).
      await startShift(const Duration(hours: 3));
      await sessions.clockOut();

      final log = (await logs.getLogs()).single;
      expect(log.bonusTime.isNegative, isTrue);
      expect(log.bonusTime.inMinutes, anyOf(-300, -299));
      expect(log.status, LogStatus.late);
      expect(LogEntry.bankBalance([log]).inMinutes, anyOf(-300, -299));
    });

    test('working the full shift leaves the bank alone, overtime adds to it',
        () async {
      await startShift(const Duration(hours: 8, minutes: 10));
      await sessions.clockOut();
      expect((await logs.getLogs()).single.bonusTime, Duration.zero);

      await sessions.clockIn();
      await sessions.updateActiveClockInTime(
          DateTime.now().subtract(const Duration(hours: 9)));
      await sessions.clockOut(); // replaces the day's entry

      expect((await logs.getLogs()).single.bonusTime,
          const Duration(minutes: 60));
    });

    test('a discarded shift leaves the day\'s existing entry untouched',
        () async {
      await addRemoteDay(DateTime.now());
      await sessions.clockIn();
      final result = await sessions.clockOut();

      expect(result.saved, isFalse);
      final all = await logs.getLogs();
      expect(all, hasLength(1));
      expect(all.single.type, LogType.remote);
    });
  });

  group('one entry per day', () {
    test('a saved shift replaces the entry already on its day', () async {
      final inAt = await startShift(const Duration(hours: 2));
      await addRemoteDay(inAt);
      expect(await logs.getLogs(), hasLength(1));

      await sessions.clockOut();

      final all = await logs.getLogs();
      expect(all, hasLength(1));
      expect(all.single.type, LogType.normal); // the remote day is gone
    });

    test('two shifts on the same day leave one entry: the latest', () async {
      // Yesterday, so both are in the past and on one day whatever the time is.
      final now = DateTime.now();
      final first = DateTime(now.year, now.month, now.day - 1, 8);
      await sessions.clockIn();
      await sessions.updateActiveClockInTime(first);
      await sessions.clockOut();

      final second = DateTime(now.year, now.month, now.day - 1, 14);
      await sessions.clockIn();
      await sessions.updateActiveClockInTime(second);
      await sessions.clockOut();

      final all = await logs.getLogs();
      expect(all, hasLength(1));
      expect(all.single.clockedInTime, second);
    });

    test('other days are left alone', () async {
      final inAt = await startShift(const Duration(hours: 2));
      final yesterday = inAt.subtract(const Duration(days: 1));
      final tomorrow = inAt.add(const Duration(days: 1));
      await addRemoteDay(yesterday);
      await addRemoteDay(tomorrow);

      await sessions.clockOut();

      final all = await logs.getLogs();
      expect(all, hasLength(3));
      expect(all.where((l) => l.type == LogType.remote), hasLength(2));
    });

    test('the entry belongs to the day the shift began', () async {
      // A shift that ran across midnight: it counts for the day it started.
      final inAt = DateTime(2026, 11, 20, 23, 0);
      await sessions.clockIn();
      await sessions.updateActiveClockInTime(inAt);
      await addRemoteDay(DateTime(2026, 11, 21));

      await sessions.clockOut(); // "now" is long after, but the day is the 20th

      final all = await logs.getLogs();
      expect(all.any((l) => l.date.day == 20 && l.type == LogType.normal),
          isTrue);
      // The 21st's entry is a different day and stays.
      expect(all.any((l) => l.date.day == 21 && l.type == LogType.remote),
          isTrue);
    });
  });

  group('logOnDay', () {
    test('finds the entry a day already has, whatever its type', () async {
      await addRemoteDay(DateTime(2026, 11, 24));
      final found = await sessions.logOnDay(DateTime(2026, 11, 24, 15));
      expect(found, isNotNull);
      expect(found!.type, LogType.remote);
    });

    test('is null for a day without one', () async {
      await addRemoteDay(DateTime(2026, 11, 24));
      expect(await sessions.logOnDay(DateTime(2026, 11, 25)), isNull);
    });
  });
}
