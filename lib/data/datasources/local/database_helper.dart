import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/constants/app_constants.dart';

/// ─────────────────────────────────────────────────────────────
///  DATABASE HELPER
///  Manages the SQLite database lifecycle (creation, versioning).
///  Uses the Singleton pattern to ensure one DB connection.
/// ─────────────────────────────────────────────────────────────
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;
  static String _dbName = 'clockout_database.db';

  // Table Names
  static const String tableLogs = 'Logs';
  static const String tableSettings = 'UserSettings';
  static const String tableActiveSession = 'ActiveSession';
  static const String tableTimeBank = 'TimeBank';

  // Column Names - Logs
  static const String colLogId = 'log_id';
  static const String colDateAdded = 'date_added';
  static const String colBonusTime = 'bonus_time';
  static const String colUserEdited = 'user_edited';
  static const String colClockedInTime = 'clocked_in_time';
  static const String colClockedOutTime = 'clocked_out_time';
  static const String colOnlineWork = 'online_work';
  static const String colVacation = 'vacation';

  // Column Names - TimeBank (one row: the balance the bank started with)
  static const String colBankId = 'bank_id';
  static const String colStartingBalance = 'starting_balance'; // minutes

  // Column Names - Settings
  static const String colSettingsId = 'settings_id';
  static const String colAccentColor = 'accent_color';
  static const String colClockFormat = 'clock_format';
  static const String colTimeDelay = 'time_delay';
  static const String colRecentColors = 'recent_colors';
  static const String colAnnualVacationDays = 'annual_vacation_days';
  static const String colRemoteDaysPerWeek = 'remote_days_per_week';

  // Column Names - ActiveSession
  static const String colSessionClockedInTime = 'clocked_in_time';
  static const String colNextAlarmIn = 'next_alarm_in';
  static const String colAccumulatedBonusTime = 'accumulated_bonus_time';
  static const String colAlarmOn = 'alarm_on';

  factory DatabaseHelper() => _instance;

  DatabaseHelper._internal();

  /// FOR TESTING ONLY: Set a custom DB name (e.g. inMemoryDatabasePath)
  static void setTestDbName(String name) => _dbName = name;

  /// FOR TESTING ONLY: Resets the singleton and closes the database.
  static void reset() {
    _database?.close();
    _database = null;
    _dbName = 'clockout_database.db';
  }

  /// Lazy getter for the database instance.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initializes the connection to the local database file.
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

  /// Runs only when the database is created for the first time.
  Future<void> _onCreate(Database db, int version) async {
    // 1. Create Logs Table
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

    // 2. Create UserSettings Table
    await db.execute('''
      CREATE TABLE $tableSettings (
        $colSettingsId INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
        $colAccentColor TEXT,
        $colClockFormat TEXT,
        $colTimeDelay INTEGER DEFAULT (30) NOT NULL,
        $colRecentColors TEXT,
        $colAnnualVacationDays INTEGER DEFAULT (${AppConstants.annualVacationDays}) NOT NULL,
        $colRemoteDaysPerWeek INTEGER DEFAULT (${AppConstants.remoteDaysPerWeek}) NOT NULL
      )
    ''');

    // 3. Create ActiveSession Table
    await db.execute('''
      CREATE TABLE $tableActiveSession (
        $colSessionClockedInTime TEXT NOT NULL,
        $colNextAlarmIn INTEGER,
        $colAccumulatedBonusTime INTEGER DEFAULT (0),
        $colAlarmOn INTEGER DEFAULT (0)
      )
    ''');

    // 4. TimeBank: the bank starts at zero
    await _ensureTimeBank(db);

    // 5. Seed initial settings
    await db.insert(tableSettings, {
      colAccentColor: '0xFF4CAF50', // Default green
      colClockFormat: '24h',
      colTimeDelay: 30,
    });
  }

  /// Handles database schema updates (Migrations).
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
      // Every existing log stays exactly as it is; the bank starts at zero,
      // so its total is unchanged.
      await _ensureTimeBank(db);
    }
    if (oldVersion < 5) {
      // The yearly vacation allowance and the weekly remote days became
      // settings. Existing rows get the old fixed values, so nothing the user
      // sees changes.
      await db.execute(
        'ALTER TABLE $tableSettings ADD COLUMN $colAnnualVacationDays '
        'INTEGER DEFAULT (${AppConstants.annualVacationDays}) NOT NULL',
      );
      await db.execute(
        'ALTER TABLE $tableSettings ADD COLUMN $colRemoteDaysPerWeek '
        'INTEGER DEFAULT (${AppConstants.remoteDaysPerWeek}) NOT NULL',
      );
    }
  }

  /// Runs every time the database is opened. A safety net: a database that
  /// reports version 4 but never got the TimeBank table (an unreleased build)
  /// gets it here instead of failing on the first read.
  Future<void> _onOpen(Database db) => _ensureTimeBank(db);

  /// Creates the one-row TimeBank table (starting balance 0) if it is missing.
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

  /// Closes the database connection.
  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}
