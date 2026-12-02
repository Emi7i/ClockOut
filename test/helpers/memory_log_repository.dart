import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/repositories/log_repository.dart';

/// The logs, in memory: a small stand-in for the database in tests.
class MemoryLogRepository implements LogRepository {
  final List<LogEntry> logs;
  MemoryLogRepository([List<LogEntry> initial = const []])
      : logs = List.of(initial);

  @override
  Future<List<LogEntry>> getLogs() async => List.of(logs);

  @override
  Future<void> addLog(LogEntry entry) async => logs.add(entry);

  @override
  Future<void> deleteAllLogs() async => logs.clear();

  @override
  Future<void> deleteLog(int id) async => logs.removeWhere((l) => l.id == id);

  @override
  Future<void> deleteLogs(List<int> ids) async =>
      logs.removeWhere((l) => ids.contains(l.id));

  @override
  Future<void> updateLog(LogEntry entry) async {
    final i = logs.indexWhere((l) => l.id == entry.id);
    if (i >= 0) logs[i] = entry;
  }
}

/// A normal day that earned [bonus] (negative = left early).
LogEntry dayWithBonus(Duration bonus, {DateTime? date, int? id}) => LogEntry(
      id: id,
      date: date ?? DateTime(2026, 11, 20),
      bonusTime: bonus,
      userEdited: false,
      onlineWork: false,
    );
