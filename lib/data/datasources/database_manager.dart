import 'package:sqflite/sqflite.dart';
import 'local/database_helper.dart';
import '../dtos/log_dto.dart';
import '../dtos/user_settings_dto.dart';
import '../dtos/active_session_dto.dart';

class DatabaseManager {
  static final DatabaseManager _instance = DatabaseManager._internal();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  factory DatabaseManager() => _instance;

  DatabaseManager._internal();

  Future<Database> get database => _dbHelper.database;

  Future<int> insertLog(LogDto log) async {
    final db = await database;
    return await db.insert(DatabaseHelper.tableLogs, log.toMap());
  }

  Future<List<LogDto>> getAllLogs() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      DatabaseHelper.tableLogs,
      orderBy: '${DatabaseHelper.colDateAdded} DESC',
    );
    return List.generate(maps.length, (i) => LogDto.fromMap(maps[i]));
  }

  Future<int> updateLog(LogDto log) async {
    final db = await database;
    return await db.update(
      DatabaseHelper.tableLogs,
      log.toMap(),
      where: '${DatabaseHelper.colLogId} = ?',
      whereArgs: [log.id],
    );
  }

  Future<int> deleteLog(int id) async {
    final db = await database;
    return await db.delete(
      DatabaseHelper.tableLogs,
      where: '${DatabaseHelper.colLogId} = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteLogs(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      for (final id in ids) {
        await txn.delete(
          DatabaseHelper.tableLogs,
          where: '${DatabaseHelper.colLogId} = ?',
          whereArgs: [id],
        );
      }
    });
  }

  Future<int> getStartingBalanceMinutes() async {
    final db = await database;
    final rows = await db.query(DatabaseHelper.tableTimeBank, limit: 1);
    if (rows.isEmpty) return 0;
    return rows.first[DatabaseHelper.colStartingBalance] as int;
  }

  Future<void> setStartingBalanceMinutes(int minutes) async {
    final db = await database;
    final updated = await db.update(
      DatabaseHelper.tableTimeBank,
      {DatabaseHelper.colStartingBalance: minutes},
    );
    if (updated == 0) {
      await db.insert(DatabaseHelper.tableTimeBank,
          {DatabaseHelper.colStartingBalance: minutes});
    }
  }

  Future<UserSettingsDto?> getSettings() async {
    final db = await database;
    final results = await db.query(DatabaseHelper.tableSettings, limit: 1);
    return results.isNotEmpty ? UserSettingsDto.fromMap(results.first) : null;
  }

  Future<int> updateSettings(UserSettingsDto settings) async {
    final db = await database;
    return await db.update(
      DatabaseHelper.tableSettings,
      settings.toMap(),
      where: '${DatabaseHelper.colSettingsId} = ?',
      whereArgs: [settings.id ?? 1],
    );
  }

  /// A column of its own that updateSettings never writes, so saving another
  /// setting cannot reset it.
  Future<bool> getAlarmSoundEnabled() async {
    final db = await database;
    final rows = await db.query(
      DatabaseHelper.tableSettings,
      columns: [DatabaseHelper.colAlarmSoundEnabled],
      limit: 1,
    );
    if (rows.isEmpty) return false;
    return rows.first[DatabaseHelper.colAlarmSoundEnabled] == 1;
  }

  Future<void> setAlarmSoundEnabled(bool enabled) async {
    final db = await database;
    await db.update(
      DatabaseHelper.tableSettings,
      {DatabaseHelper.colAlarmSoundEnabled: enabled ? 1 : 0},
    );
  }

  Future<ActiveSessionDto?> getActiveSession() async {
    final db = await database;
    final results = await db.query(DatabaseHelper.tableActiveSession, limit: 1);
    return results.isNotEmpty ? ActiveSessionDto.fromMap(results.first) : null;
  }

  Future<void> setActiveSession(ActiveSessionDto session) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(DatabaseHelper.tableActiveSession);
      await txn.insert(DatabaseHelper.tableActiveSession, session.toMap());
    });
  }

  Future<void> clearActiveSession() async {
    final db = await database;
    await db.delete(DatabaseHelper.tableActiveSession);
  }

  Future<void> close() async {
    await _dbHelper.close();
  }
}
