import '../entities/log_entry.dart';

abstract interface class LogRepository {
  static late LogRepository Function() build;

  Future<List<LogEntry>> getLogs();

  Future<void> addLog(LogEntry entry);

  Future<void> deleteAllLogs();

  Future<void> deleteLog(int id);

  Future<void> updateLog(LogEntry entry);
}
