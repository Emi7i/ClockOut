part of 'logs_bloc.dart';

sealed class LogsState {
  const LogsState();
}

final class LogsLoading extends LogsState {
  const LogsLoading();
}

final class LogsLoaded extends LogsState {
  final List<LogEntry> entries;

  final double hoursWorked;

  final double hoursTarget;

  final bool isWeeklyView;

  const LogsLoaded({
    required this.entries,
    required this.hoursWorked,
    required this.hoursTarget,
    this.isWeeklyView = true,
  });

  double get progress => (hoursWorked / hoursTarget).clamp(0.0, 1.0);
}

final class LogsError extends LogsState {
  final String message;
  const LogsError(this.message);
}
