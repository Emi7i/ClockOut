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
