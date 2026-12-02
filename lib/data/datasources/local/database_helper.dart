import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  static String _dbName = 'clockout_database.db';

  static const String tableLogs = 'Logs';
  static const String tableSettings = 'UserSettings';
  static const String tableActiveSession = 'ActiveSession';
  static const String tableTimeBank = 'TimeBank';

  static const String colLogId = 'log_id';
  static const String colDateAdded = 'date_added';
  static const String colBonusTime = 'bonus_time';
  static const String colUserEdited = 'user_edited';
  static const String colClockedInTime = 'clocked_in_time';
  static const String colClockedOutTime = 'clocked_out_time';
  static const String colOnlineWork = 'online_work';
  static const String colVacation = 'vacation';

  static const String colBankId = 'bank_id';
  static const String colStartingBalance = 'starting_balance'; // minutes

  static const String colSettingsId = 'settings_id';
  static const String colAccentColor = 'accent_color';
  static const String colClockFormat = 'clock_format';
  static const String colTimeDelay = 'time_delay';
  static const String colRecentColors = 'recent_colors';
  static const String colAnnualVacationDays = 'annual_vacation_days';
  static const String colRemoteDaysPerWeek = 'remote_days_per_week';
  // Deliberately not part of UserSettingsDto: the whole-row settings write must
  // never touch it.
  static const String colAlarmSoundEnabled = 'alarm_sound_enabled';
  static const String colThemeMode = 'theme_mode';

  static const String colSessionClockedInTime = 'clocked_in_time';
  static const String colNextAlarmIn = 'next_alarm_in';
  static const String colAccumulatedBonusTime = 'accumulated_bonus_time';
  static const String colAlarmOn = 'alarm_on';

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  /// For tests only (e.g. inMemoryDatabasePath).
  static void setTestDbName(String name) => _dbName = name;

  static void reset() {
    _database?.close();
    _database = null;
    _dbName = 'clockout_database.db';
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path;
    if (_dbName == inMemoryDatabasePath) {
      path = inMemoryDatabasePath;
    } else {
      final dbPath = await getDatabasesPath();
      path = join(dbPath, _dbName);
    }

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: _onOpen,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableLogs (
        $colLogId INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        $colDateAdded TEXT NOT NULL,
        $colBonusTime INTEGER DEFAULT (0) NOT NULL,
        $colUserEdited NUMERIC DEFAULT (0) NOT NULL,
        $colClockedInTime TEXT,
        $colClockedOutTime TEXT,
        $colOnlineWork INTEGER DEFAULT (0),
        $colVacation INTEGER DEFAULT (0) NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableSettings (
        $colSettingsId INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        $colAccentColor TEXT,
        $colClockFormat TEXT,
        $colTimeDelay INTEGER DEFAULT (30) NOT NULL,
        $colRecentColors TEXT,
        $colAnnualVacationDays INTEGER DEFAULT (${AppConstants.annualVacationDays}) NOT NULL,
        $colRemoteDaysPerWeek INTEGER DEFAULT (${AppConstants.remoteDaysPerWeek}) NOT NULL,
        $colAlarmSoundEnabled INTEGER DEFAULT (0) NOT NULL,
        $colThemeMode TEXT DEFAULT ('dark') NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableActiveSession (
        $colSessionClockedInTime TEXT NOT NULL,
        $colNextAlarmIn INTEGER,
        $colAccumulatedBonusTime INTEGER DEFAULT (0),
        $colAlarmOn INTEGER DEFAULT (0)
      )
    ''');

    await _ensureTimeBank(db);

    await db.insert(tableSettings, {
      colAccentColor: '0xFF4CAF50', // Default green
      colClockFormat: '24h',
      colTimeDelay: 30,
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
          'ALTER TABLE $tableSettings ADD COLUMN $colRecentColors TEXT');
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE $tableLogs ADD COLUMN $colVacation INTEGER DEFAULT (0) NOT NULL',
      );
    }
    if (oldVersion < 4) {
      await _ensureTimeBank(db);
    }
    if (oldVersion < 5) {
      await _addV5SettingsColumns(db);
    }
  }

  /// Existing rows get the old fixed values, so nothing the user sees changes.
  static final Map<String, String> _v5SettingsColumns = {
    colAnnualVacationDays:
        'INTEGER DEFAULT (${AppConstants.annualVacationDays}) NOT NULL',
    colRemoteDaysPerWeek:
        'INTEGER DEFAULT (${AppConstants.remoteDaysPerWeek}) NOT NULL',
    colAlarmSoundEnabled: 'INTEGER DEFAULT (0) NOT NULL',
    colThemeMode: "TEXT DEFAULT ('dark') NOT NULL",
  };

  Future<void> _addV5SettingsColumns(Database db) async {
    final existing = (await db.rawQuery('PRAGMA table_info($tableSettings)'))
        .map((row) => row['name'] as String)
        .toSet();
    for (final column in _v5SettingsColumns.entries) {
      if (!existing.contains(column.key)) {
        await db.execute(
            'ALTER TABLE $tableSettings ADD COLUMN ${column.key} ${column.value}');
      }
    }
  }

  /// Safety net for unreleased builds: re-creates what a v4/v5 database made
  /// earlier in development lacks.
  Future<void> _onOpen(Database db) async {
    await _ensureTimeBank(db);
    await _addV5SettingsColumns(db);
  }

  Future<void> _ensureTimeBank(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableTimeBank (
        $colBankId INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        $colStartingBalance INTEGER DEFAULT (0) NOT NULL
      )
    ''');
    await db.execute(
      'INSERT INTO $tableTimeBank ($colStartingBalance) '
      'SELECT 0 WHERE NOT EXISTS (SELECT 1 FROM $tableTimeBank)',
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
