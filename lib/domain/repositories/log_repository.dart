import '../entities/log_entry.dart';

abstract interface class LogRepository {
  static late LogRepository Function() build;

  Future<List<LogEntry>> getLogs();

  Future<void> addLog(LogEntry entry);

  Future<void> deleteAllLogs();

  Future<void> deleteLog(int id);

  /// All or nothing: either every id is removed or none is.
  Future<void> deleteLogs(List<int> ids);

  Future<void> updateLog(LogEntry entry);
}
