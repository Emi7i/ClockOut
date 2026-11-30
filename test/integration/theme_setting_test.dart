import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/user_settings_repository_impl.dart';
import 'package:clock_app/domain/entities/app_theme_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The "Theme" setting is a column of `UserSettings` (schema v5, still
/// unreleased). It starts dark, is remembered, survives a change of any other
/// setting (the bloc writes the whole row), and a v5 database made before the
/// column existed gets it on open.
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const dbName = 'theme_setting_test.db';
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

  test('a fresh database starts dark', () async {
    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());

    expect((await repo.getSettings()).themeMode, AppThemeMode.dark);
  });

  test('the chosen theme is saved, and kept when another setting changes',
      () async {
    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());

    await repo.updateSettings(
        (await repo.getSettings()).copyWith(themeMode: AppThemeMode.light));
    expect((await repo.getSettings()).themeMode, AppThemeMode.light);

    // Another setting is saved the way the bloc does it: the whole row.
    await repo.updateSettings(
        (await repo.getSettings()).copyWith(alarmDelayMinutes: 15));
    final settings = await repo.getSettings();
    expect(settings.themeMode, AppThemeMode.light);
    expect(settings.alarmDelayMinutes, 15);

    // And back.
    await repo.updateSettings(
        settings.copyWith(themeMode: AppThemeMode.dark));
    expect((await repo.getSettings()).themeMode, AppThemeMode.dark);
  });

  test('a v5 database made before the theme column gets it, dark, and keeps '
      'every other setting', () async {
    final early = await openDatabase(
      dbPath,
      version: 5,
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
        // v5 as it was before the theme: the three allowance/alarm columns.
        await db.execute('''
          CREATE TABLE UserSettings (
            settings_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            accent_color TEXT, clock_format TEXT,
            time_delay INTEGER DEFAULT (30) NOT NULL, recent_colors TEXT,
            annual_vacation_days INTEGER DEFAULT (22) NOT NULL,
            remote_days_per_week INTEGER DEFAULT (1) NOT NULL,
            alarm_sound_enabled INTEGER DEFAULT (0) NOT NULL
          )
        ''');
        await db.insert('UserSettings', {
          'accent_color': '0xFFFF4081',
          'clock_format': '12h',
          'time_delay': 45,
          'annual_vacation_days': 27,
          'remote_days_per_week': 3,
          'alarm_sound_enabled': 1,
        });
      },
    );
    await early.close();

    DatabaseHelper.setTestDbName(dbName);
    final repo = UserSettingsRepositoryImpl(DatabaseManager());
    final settings = await repo.getSettings();

    expect(settings.themeMode, AppThemeMode.dark);
    expect(settings.accentColorHex, 0xFFFF4081);
    expect(settings.is12HourFormat, isTrue);
    expect(settings.alarmDelayMinutes, 45);
    expect(settings.annualVacationDays, 27);
    expect(settings.remoteDaysPerWeek, 3);
    expect(await repo.getAlarmSoundEnabled(), isTrue);

    // It can be saved on that database too.
    await repo.updateSettings(settings.copyWith(themeMode: AppThemeMode.light));
    expect((await repo.getSettings()).themeMode, AppThemeMode.light);
  });
}
