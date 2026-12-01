part of 'calendar_bloc.dart';

final class CalendarState {
  final DateTime visibleMonth;

  final DateTime selectedDay;

  /// Widgets use this instead of reading the clock, so tests can pin the date.
  final DateTime today;

  final Map<DateTime, LogEntry> logByDay;

  final Duration startingBalance;

  final bool isLoading;

  const CalendarState({
    required this.visibleMonth,
    required this.selectedDay,
    required this.today,
    this.logByDay = const {},
    this.startingBalance = Duration.zero,
    this.isLoading = true,
  });

  LogEntry? logOn(DateTime day) => logByDay[MonthGrid.dateOnly(day)];

  /// Logs on the days from [from] to [to], both included, oldest first. Days
  /// without a log are simply absent.
  List<LogEntry> logsBetween(DateTime from, DateTime to) {
    final start = MonthGrid.dateOnly(from);
    final end = MonthGrid.dateOnly(to);
    final days = logByDay.keys
        .where((d) => !d.isBefore(start) && !d.isAfter(end))
        .toList()
      ..sort();
    return [for (final day in days) logByDay[day]!];
  }

  Duration get bankBalance =>
      startingBalance + LogEntry.bankBalance(logByDay.values);

  String? catOn(DateTime day) {
    final log = logOn(day);
    return log == null ? null : CatAssets.forLog(log);
  }

  CalendarState copyWith({
    DateTime? visibleMonth,
    DateTime? selectedDay,
    Map<DateTime, LogEntry>? logByDay,
    Duration? startingBalance,
    bool? isLoading,
  }) =>
      CalendarState(
        visibleMonth: visibleMonth ?? this.visibleMonth,
        selectedDay: selectedDay ?? this.selectedDay,
        today: today,
        logByDay: logByDay ?? this.logByDay,
        startingBalance: startingBalance ?? this.startingBalance,
        isLoading: isLoading ?? this.isLoading,
      );
}
