part of 'clock_bloc.dart';

/// ─────────────────────────────────────────────────────────────
///  CLOCK STATES
/// ─────────────────────────────────────────────────────────────
sealed class ClockState {
  const ClockState();
}

/// Initial load in progress.
final class ClockLoading extends ClockState {
  const ClockLoading();
}

/// Not clocked in – shows the Clock In screen.
final class ClockIdle extends ClockState {
  final DateTime currentTime;
  final bool alarmEnabled;

  /// Set when the user tried to start a shift but today already has a log
  /// entry: the shift was NOT started and the UI should ask whether to
  /// replace this entry.
  final LogEntry? conflictingLog;

  /// True on the state right after a shift was ended inside the grace period
  /// and therefore not saved (the UI says so once).
  final bool sessionTooShort;

  const ClockIdle({
    required this.currentTime,
    this.alarmEnabled = false,
    this.conflictingLog,
    this.sessionTooShort = false,
  });
}

/// Actively clocked in – shows the Clocked In screen.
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

/// An error occurred.
final class ClockError extends ClockState {
  final String message;
  const ClockError(this.message);
}
