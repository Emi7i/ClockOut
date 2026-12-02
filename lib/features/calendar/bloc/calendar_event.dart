part of 'calendar_bloc.dart';

sealed class CalendarEvent {
  const CalendarEvent();
}

final class CalendarStarted extends CalendarEvent {
  const CalendarStarted();
}

final class CalendarMonthChanged extends CalendarEvent {
  final DateTime month;
  const CalendarMonthChanged(this.month);
}

/// Shows today's month and selects today.
final class CalendarTodayRequested extends CalendarEvent {
  const CalendarTodayRequested();
}

final class CalendarDaySelected extends CalendarEvent {
  final DateTime day;
  const CalendarDaySelected(this.day);
}

final class CalendarLogsAdded extends CalendarEvent {
  final List<LogEntry> entries;
  const CalendarLogsAdded(this.entries);
}

/// [additional] holds the extra days when a vacation was stretched; added in
/// the same step.
final class CalendarLogUpdated extends CalendarEvent {
  final LogEntry entry;
  final List<LogEntry> additional;

  const CalendarLogUpdated(this.entry, {this.additional = const []});
}

final class CalendarLogDeleted extends CalendarEvent {
  final LogEntry entry;
  const CalendarLogDeleted(this.entry);
}

final class CalendarLogsDeleted extends CalendarEvent {
  final List<LogEntry> entries;
  const CalendarLogsDeleted(this.entries);
}

/// Puts back logs removed by [CalendarLogsDeleted], with their old ids.
final class CalendarLogsRestored extends CalendarEvent {
  final List<LogEntry> entries;
  const CalendarLogsRestored(this.entries);
}
