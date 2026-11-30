import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/user_settings_repository_impl.dart';
import 'package:clock_app/domain/use_cases/get_annual_vacation_days_use_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Schema v5 adds the yearly vacation allowance to `UserSettings`. An older
/// database must open with everything else the user set untouched and the
/// allowance at the old fixed 22, so nothing they see changes.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const dbName = 'vacation_days_setting_test.db';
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

  test('a fresh database gives 22 days a year', () async {
    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());

    expect((await repo.getSettings()).annualVacationDays, 22);
    expect(await GetAnnualVacationDaysUseCase(repo)(), 22);
  });

  test('a v4 database opens as v5: other settings intact, 22 days a year',
      () async {
    final v4 = await openDatabase(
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
            vacation INTEGER DEFAULT (0) NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE UserSettings (
            settings_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            accent_color TEXT, clock_format TEXT,
            time_delay INTEGER DEFAULT (30) NOT NULL, recent_colors TEXT
          )
        ''');
        await db.insert('UserSettings', {
          'accent_color': '0xFFFF4081',
          'clock_format': '12h',
          'time_delay': 45,
          'recent_colors': '0xFF00E5FF,0xFF7C4DFF',
        });
      },
    );
    await v4.close();

    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());
    final settings = await repo.getSettings();

    expect(settings.annualVacationDays, 22);
    expect(settings.accentColorHex, 0xFFFF4081);
    expect(settings.is12HourFormat, isTrue);
    expect(settings.alarmDelayMinutes, 45);
    expect(settings.recentAccentColors, [0xFF00E5FF, 0xFF7C4DFF]);
  });

  test('the chosen allowance is saved, and kept when another setting changes',
      () async {
    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());

    await repo.updateSettings(
        (await repo.getSettings()).copyWith(annualVacationDays: 28));
    expect(await GetAnnualVacationDaysUseCase(repo)(), 28);

    // Another setting is saved the way the bloc does it: the whole row.
    await repo.updateSettings(
        (await repo.getSettings()).copyWith(alarmDelayMinutes: 15));
    final settings = await repo.getSettings();
    expect(settings.annualVacationDays, 28);
    expect(settings.alarmDelayMinutes, 15);
  });
}
