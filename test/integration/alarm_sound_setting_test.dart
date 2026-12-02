import 'package:clock_app/data/datasources/database_manager.dart';
import 'package:clock_app/data/datasources/local/database_helper.dart';
import 'package:clock_app/data/repositories/user_settings_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// The alarm sound (the home scene's Alarm button and the "Alarm sound" switch
/// in Settings) is remembered in a `UserSettings` column of its own, added in
/// schema v5. It must survive closing the app, and saving any other setting
/// must not switch it back (Settings writes the whole settings row).
void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const dbName = 'alarm_sound_setting_test.db';
  late String dbPath;

  UserSettingsRepositoryImpl openRepo() {
    DatabaseHelper.setTestDbName(dbName);
    return UserSettingsRepositoryImpl(DatabaseManager());
  }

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

  test('a fresh database has the alarm sound off, and it can be turned on and '
      'off', () async {
    final repo = openRepo();
    expect(await repo.getAlarmSoundEnabled(), isFalse);

    await repo.setAlarmSoundEnabled(true);
    expect(await repo.getAlarmSoundEnabled(), isTrue);

    await repo.setAlarmSoundEnabled(false);
    expect(await repo.getAlarmSoundEnabled(), isFalse);
  });

  test('it is still there after the app is closed and opened again', () async {
    await openRepo().setAlarmSoundEnabled(true);

    // The app is closed: the connection goes away, the file stays.
    await DatabaseManager().close();

    expect(await openRepo().getAlarmSoundEnabled(), isTrue);
  });

  test('saving another setting does not switch it back', () async {
    final repo = openRepo();
    await repo.setAlarmSoundEnabled(true);

    // How the Settings screen saves anything: the whole row it loaded.
    final loaded = await repo.getSettings();
    await repo.updateSettings(loaded.copyWith(
      alarmDelayMinutes: 15,
      annualVacationDays: 30,
      remoteDaysPerWeek: 3,
    ));

    expect(await repo.getAlarmSoundEnabled(), isTrue);
    final settings = await repo.getSettings();
    expect(settings.alarmDelayMinutes, 15);
    expect(settings.annualVacationDays, 30);
    expect(settings.remoteDaysPerWeek, 3);
  });

  test('turning it on or off leaves every other setting as it was', () async {
    final repo = openRepo();
    await repo.updateSettings((await repo.getSettings()).copyWith(
      accentColorHex: 0xFFFF4081,
      is12HourFormat: true,
      alarmDelayMinutes: 45,
      recentAccentColors: [0xFF00E5FF],
      annualVacationDays: 28,
      remoteDaysPerWeek: 2,
    ));

    await repo.setAlarmSoundEnabled(true);

    final settings = await repo.getSettings();
    expect(settings.accentColorHex, 0xFFFF4081);
    expect(settings.is12HourFormat, isTrue);
    expect(settings.alarmDelayMinutes, 45);
    expect(settings.recentAccentColors, [0xFF00E5FF]);
    expect(settings.annualVacationDays, 28);
    expect(settings.remoteDaysPerWeek, 2);
  });

  test('a v4 database opens as v5: the alarm sound is off, the rest intact',
      () async {
    final v4 = await openDatabase(
      dbPath,
      version: 4,
      onCreate: (db, _) async {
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
        });
      },
    );
    await v4.close();

    final repo = openRepo();
    expect(await repo.getAlarmSoundEnabled(), isFalse);
    expect((await repo.getSettings()).alarmDelayMinutes, 45);

    await repo.setAlarmSoundEnabled(true);
    expect(await repo.getAlarmSoundEnabled(), isTrue);
  });

  test('a database that is already v5 but was made before the newer settings '
      'columns existed gets them when it is opened', () async {
    // An unreleased build: v5, with only the first column v5 added.
    final early = await openDatabase(
      dbPath,
      version: 5,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE UserSettings (
            settings_id INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
            accent_color TEXT, clock_format TEXT,
            time_delay INTEGER DEFAULT (30) NOT NULL, recent_colors TEXT,
            annual_vacation_days INTEGER DEFAULT (22) NOT NULL
          )
        ''');
        await db.insert('UserSettings', {
          'accent_color': '0xFFFF4081',
          'clock_format': '24h',
          'time_delay': 20,
          'annual_vacation_days': 27,
        });
      },
    );
    await early.close();

    final repo = openRepo();
    final settings = await repo.getSettings();
    expect(settings.annualVacationDays, 27); // what was there is kept
    expect(settings.remoteDaysPerWeek, 1); // the missing ones get defaults
    expect(await repo.getAlarmSoundEnabled(), isFalse);

    // And they can be written.
    await repo.updateSettings(settings.copyWith(remoteDaysPerWeek: 4));
    await repo.setAlarmSoundEnabled(true);
    expect((await repo.getSettings()).remoteDaysPerWeek, 4);
    expect(await repo.getAlarmSoundEnabled(), isTrue);
  });
}
