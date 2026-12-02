import '../../domain/entities/log_entry.dart';
import '../../domain/repositories/log_repository.dart';
import '../datasources/database_manager.dart';
import '../mappers/log_mapper.dart';
import '../datasources/local/database_helper.dart';

class LogRepositoryImpl implements LogRepository {
  final DatabaseManager _dbManager;

  LogRepositoryImpl(this._dbManager);

  @override
  Future<List<LogEntry>> getLogs() async {
    final dtos = await _dbManager.getAllLogs();
    return dtos.map(LogMapper.toEntity).toList();
  }

  @override
  Future<void> addLog(LogEntry entry) async {
    await _dbManager.insertLog(LogMapper.toDto(entry));
  }

  @override
  Future<void> deleteAllLogs() async {
    final db = await _dbManager.database;
    await db.delete(DatabaseHelper.tableLogs);
  }

  @override
  Future<void> deleteLog(int id) async {
    await _dbManager.deleteLog(id);
  }

  @override
  Future<void> deleteLogs(List<int> ids) => _dbManager.deleteLogs(ids);

  @override
  Future<void> updateLog(LogEntry entry) async {
    await _dbManager.updateLog(LogMapper.toDto(entry));
  }
}
