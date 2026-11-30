import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/active_session_repository_impl.dart';
import 'package:clock_app/data/repositories/bank_repository_impl.dart';
import 'package:clock_app/data/repositories/log_repository_impl.dart';
import 'package:clock_app/data/repositories/user_settings_repository_impl.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/use_cases/adjust_bank_use_case.dart';
import 'package:clock_app/domain/use_cases/get_annual_vacation_days_use_case.dart';
import 'package:clock_app/domain/use_cases/get_logs_use_case.dart';
import 'package:clock_app/domain/use_cases/get_starting_balance_use_case.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The bank is the sum of the logs' bonuses, read from the real database.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late DatabaseManager dbManager;
  late ActiveSessionRepositoryImpl sessions;
  late LogRepositoryImpl logs;
  late BankRepositoryImpl bank;
  late AdjustBankUseCase adjust;
  late NightStatsCubit stats;

  setUp(() {
    DatabaseHelper.reset();
    DatabaseHelper.setTestDbName(inMemoryDatabasePath);
    dbManager = DatabaseManager();
    sessions = ActiveSessionRepositoryImpl(dbManager);
    logs = LogRepositoryImpl(dbManager);
    bank = BankRepositoryImpl(dbManager);
    adjust = AdjustBankUseCase(logs, bank);
    stats = NightStatsCubit(
      getLogs: GetLogsUseCase(logs),
      getStartingBalance: GetStartingBalanceUseCase(bank),
      getAnnualVacationDays:
          GetAnnualVacationDaysUseCase(UserSettingsRepositoryImpl(dbManager)),
    );
  });

  tearDown(() async {
    await stats.close();
    await dbManager.close();
    DatabaseHelper.reset();
  });

  Future<void> shift(Duration ran) async {
    await sessions.clockIn();
    await sessions.updateActiveClockInTime(DateTime.now().subtract(ran));
    await sessions.clockOut();
  }

  test('an early clock-out lowers the real bank, overtime raises it',
      () async {
    await shift(const Duration(hours: 3)); // 5 h short
    await stats.refresh();
    expect(stats.state.bank.inMinutes, anyOf(-300, -299));

    // Replaces the day's entry: now 1 h over.
    await shift(const Duration(hours: 9));
    await stats.refresh();
    expect(stats.state.bank, const Duration(hours: 1));
  });

  test('overtime is rounded down to 30-minute steps', () async {
    await shift(const Duration(hours: 17)); // 9 h over
    await stats.refresh();
    expect(stats.state.bank, const Duration(hours: 9));
  });

  test('a bank-paid vacation takes a full day from the bank', () async {
    await logs.addLog(LogEntry(
      date: DateTime(2026, 11, 20),
      bonusTime: const Duration(hours: 10),
      userEdited: false,
      onlineWork: false,
    ));
    await logs.addLog(LogEntry.manual(
      type: LogType.vacation,
      day: DateTime(2026, 11, 21),
      shiftDuration: const Duration(hours: 8),
      useBank: true,
    ));
    await stats.refresh();
    expect(stats.state.bank, const Duration(hours: 2));
  });

  test('deleting all logs empties the bank', () async {
    await logs.addLog(LogEntry(
      date: DateTime(2026, 11, 20),
      bonusTime: const Duration(hours: 9),
      userEdited: false,
      onlineWork: false,
    ));
    await stats.refresh();
    expect(stats.state.bank, const Duration(hours: 9));

    await logs.deleteAllLogs();
    await stats.refresh();
    expect(stats.state.bank, Duration.zero);
  });

  group('adjusting the bank (real database)', () {
    Future<void> day(int bonusHours, {int dayOfMonth = 20}) =>
        logs.addLog(LogEntry(
          date: DateTime(2026, 11, dayOfMonth),
          bonusTime: Duration(hours: bonusHours),
          userEdited: false,
          onlineWork: false,
        ));

    test('the moon follows an adjustment', () async {
      await day(3);
      await stats.refresh();
      expect(stats.state.bank, const Duration(hours: 3));

      final change = await adjust(const Duration(hours: 10));
      await stats.refresh();

      expect(change, const Duration(hours: 7));
      expect(stats.state.bank, const Duration(hours: 10));
      expect(await bank.getStartingBalance(), const Duration(hours: 7));
    });

    test('later shifts add to the adjusted bank', () async {
      await adjust(const Duration(hours: 10));
      await shift(const Duration(hours: 9)); // 1 h over
      await stats.refresh();
      expect(stats.state.bank, const Duration(hours: 11));
    });

    test('editing a past day moves the bank by the edit, not the start',
        () async {
      await day(3, dayOfMonth: 10);
      await adjust(const Duration(hours: 10)); // start = 7 h
      final row = (await logs.getLogs()).single;

      // The day is edited: it earned 5 h, not 3.
      await logs.updateLog(LogEntry(
        id: row.id,
        date: row.date,
        bonusTime: const Duration(hours: 5),
        userEdited: true,
        onlineWork: false,
      ));
      await stats.refresh();

      expect(stats.state.bank, const Duration(hours: 12));
      expect(await bank.getStartingBalance(), const Duration(hours: 7));
    });

    test('deleting all logs leaves the starting balance', () async {
      await day(3);
      await adjust(const Duration(hours: 10));

      await logs.deleteAllLogs();
      await stats.refresh();

      expect(stats.state.bank, const Duration(hours: 7));
    });
  });
}
