part of 'clock_bloc.dart';

sealed class ClockState {
  const ClockState();
}

final class ClockLoading extends ClockState {
  const ClockLoading();
}

final class ClockIdle extends ClockState {
  final DateTime currentTime;
  final bool alarmEnabled;

  /// Set when today already has a log: the shift was NOT started and the UI
  /// asks.
  final LogEntry? conflictingLog;

  /// Right after a shift ended inside the grace period (not saved); the UI says
  /// so once.
  final bool sessionTooShort;

  const ClockIdle({
    required this.currentTime,
    this.alarmEnabled = false,
    this.conflictingLog,
    this.sessionTooShort = false,
  });
}

final class ClockActive extends ClockState {
  final DateTime currentTime;
  final DateTime clockedInAt;
  final Duration remaining; // time until end-of-shift
  final bool alarmEnabled;
  final Duration? nextAlarmIn; // null when alarm is off
  final bool isRinging; // true when an alarm is currently firing

  const ClockActive({
    required this.currentTime,
    required this.clockedInAt,
    required this.remaining,
    this.alarmEnabled = false,
    this.nextAlarmIn,
    this.isRinging = false,
  });
}

final class ClockError extends ClockState {
  final String message;
  const ClockError(this.message);
}
