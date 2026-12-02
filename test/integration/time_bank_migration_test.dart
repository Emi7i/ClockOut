import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/bank_repository_impl.dart';
import 'package:clock_app/data/repositories/log_repository_impl.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/stats/ledger_stats.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Schema v4 adds the TimeBank table (the bank's starting balance). Every
/// older database must open with all its logs intact and a starting balance
/// of 0, so the bank total does not move.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const dbName = 'time_bank_migration_test.db';
  late String dbPath;

  setUp(() async {
    DatabaseHelper.reset();
    dbPath = join(await getDatabasesPath(), dbName);
    await deleteDatabase(dbPath);
  });

  tearDown(() async {
    await DatabaseManager().close();
    DatabaseHelper.reset();
    await deleteDatabase(dbPath);
  });

  const settingsTable = '''
    CREATE TABLE UserSettings (
      settings_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
      accent_color TEXT, clock_format TEXT,
      time_delay INTEGER DEFAULT (30) NOT NULL, recent_colors TEXT
    )
  ''';

  /// The rows an older database might hold: a worked day, TWO rows on one day
  /// (from before the one-entry-per-day rule), a remote day and a bank-paid
  /// vacation. Total bonus: 45 + 30 - 15 + 0 - 480 = -420 minutes.
  Future<void> seed(Database db, {required bool withVacationColumn}) async {
    Map<String, Object?> row(String date, int bonus,
            {int online = 0, int vacation = 0}) =>
        {
          'date_added': date,
          'bonus_time': bonus,
          'user_edited': 0,
          'online_work': online,
          if (withVacationColumn) 'vacation': vacation,
        };
    await db.insert('Logs', row('2026-11-20T07:00:00.000', 45));
    await db.insert('Logs', row('2026-11-21T07:00:00.000', 30));
    await db.insert('Logs', row('2026-11-21T17:00:00.000', -15)); // same day
    await db.insert('Logs', row('2026-11-22T00:00:00.000', 0, online: 1));
    if (withVacationColumn) {
      await db.insert(
          'Logs', row('2026-11-23T00:00:00.000', -480, vacation: 1));
    }
  }

  Future<void> expectOpensWithEveryRowAndNoMovement({
    required int rows,
    required Duration bank,
  }) async {
    DatabaseHelper.setTestDbName(dbName);
    final manager = DatabaseManager();
    final logs = await LogRepositoryImpl(manager).getLogs();
    final start = await BankRepositoryImpl(manager).getStartingBalance();

    expect(logs, hasLength(rows)); // nothing dropped, nothing folded
    expect(start, Duration.zero);
    expect(bankBalance(logs, startingBalance: start), bank);
  }

  test('a fresh database starts the bank at 0', () async {
    DatabaseHelper.setTestDbName(dbName);
    final manager = DatabaseManager();
    expect(await BankRepositoryImpl(manager).getStartingBalance(),
        Duration.zero);
    expect(await LogRepositoryImpl(manager).getLogs(), isEmpty);
  });

  test('a v3 database opens as v4: every log intact, starting balance 0',
      () async {
    final v3 = await openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE Logs (
            log_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_added TEXT NOT NULL,
            bonus_time INTEGER DEFAULT (0) NOT NULL,
            user_edited NUMERIC DEFAULT (0) NOT NULL,
            clocked_in_time TEXT,
            clocked_out_time TEXT,
            online_work INTEGER DEFAULT (0),
            vacation INTEGER DEFAULT (0) NOT NULL
          )
        ''');
        await db.execute(settingsTable);
        await seed(db, withVacationColumn: true);
      },
    );
    await v3.close();

    await expectOpensWithEveryRowAndNoMovement(
      rows: 5,
      bank: const Duration(minutes: -420),
    );
  });

  test('a v2 database (no vacation column) opens as v4 the same way',
      () async {
    final v2 = await openDatabase(
      dbPath,
      version: 2,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE Logs (
            log_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_added TEXT NOT NULL,
            bonus_time INTEGER DEFAULT (0) NOT NULL,
            user_edited NUMERIC DEFAULT (0) NOT NULL,
            clocked_in_time TEXT,
            clocked_out_time TEXT,
            online_work INTEGER DEFAULT (0)
          )
        ''');
        await db.execute(settingsTable);
        await seed(db, withVacationColumn: false);
      },
    );
    await v2.close();

    await expectOpensWithEveryRowAndNoMovement(
      rows: 4,
      bank: const Duration(minutes: 60),
    );
  });

  test('the old rows still read as the same kinds of day after the upgrade',
      () async {
    final v3 = await openDatabase(
      dbPath,
      version: 3,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE Logs (
            log_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_added TEXT NOT NULL,
            bonus_time INTEGER DEFAULT (0) NOT NULL,
            user_edited NUMERIC DEFAULT (0) NOT NULL,
            clocked_in_time TEXT,
            clocked_out_time TEXT,
            online_work INTEGER DEFAULT (0),
            vacation INTEGER DEFAULT (0) NOT NULL
          )
        ''');
        await db.execute(settingsTable);
        await seed(db, withVacationColumn: true);
      },
    );
    await v3.close();

    DatabaseHelper.setTestDbName(dbName);
    final logs = await LogRepositoryImpl(DatabaseManager()).getLogs();
    final now = DateTime(2026, 11, 24);

    expect(logs.where((l) => l.type == LogType.remote), hasLength(1));
    expect(logs.where((l) => l.type == LogType.vacation), hasLength(1));
    expect(logs.where((l) => l.usedBank), hasLength(1));
    // The bank-paid vacation is not one of the 22 days; the remote day is
    // this week's (Sunday 2026-11-22).
    expect(vacationDaysTaken(logs, now: now), 0);
    expect(remoteStatusOf(logs, now: now).available, isFalse);
  });

  test('a v4 database that never got the TimeBank table gets it on open',
      () async {
    // What an unreleased v4 build left behind: version 4, a flag column on
    // Logs, and no TimeBank table (so onUpgrade does not run).
    final stale = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE Logs (
            log_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            date_added TEXT NOT NULL,
            bonus_time INTEGER DEFAULT (0) NOT NULL,
            user_edited NUMERIC DEFAULT (0) NOT NULL,
            clocked_in_time TEXT,
            clocked_out_time TEXT,
            online_work INTEGER DEFAULT (0),
            vacation INTEGER DEFAULT (0) NOT NULL,
            adjustment INTEGER DEFAULT (0) NOT NULL
          )
        ''');
        await db.execute(settingsTable);
        await seed(db, withVacationColumn: true);
      },
    );
    await stale.close();

    await expectOpensWithEveryRowAndNoMovement(
      rows: 5,
      bank: const Duration(minutes: -420),
    );
  });

  test('the starting balance survives closing and reopening the database',
      () async {
    DatabaseHelper.setTestDbName(dbName);
    await BankRepositoryImpl(DatabaseManager())
        .setStartingBalance(const Duration(hours: 12, minutes: 30));

    await DatabaseManager().close();
    DatabaseHelper.reset();
    DatabaseHelper.setTestDbName(dbName);

    expect(await BankRepositoryImpl(DatabaseManager()).getStartingBalance(),
        const Duration(hours: 12, minutes: 30));
  });
}
