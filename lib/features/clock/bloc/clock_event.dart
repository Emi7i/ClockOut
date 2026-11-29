part of 'clock_bloc.dart';

/// ─────────────────────────────────────────────────────────────
///  CLOCK EVENTS
///  Add a new user action by creating a new [ClockEvent] subclass.
/// ─────────────────────────────────────────────────────────────
sealed class ClockEvent {
  const ClockEvent();
}

/// App started or screen resumed – load current session state.
final class ClockStarted extends ClockEvent {
  const ClockStarted();
}

/// User tapped Start Shift.
///
/// If today already has a log entry the bloc does not start the shift: it
/// goes back to [ClockIdle] with the entry in `conflictingLog`, so the UI can
/// ask. [confirmedReplace] says the user agreed to replace it (the entry is
/// replaced when the new shift is saved).
final class ClockInRequested extends ClockEvent {
  final bool confirmedReplace;
  const ClockInRequested({this.confirmedReplace = false});
}

/// The user said no to replacing today's entry: forget the question.
final class ClockInConflictDismissed extends ClockEvent {
  const ClockInConflictDismissed();
}

/// User tapped the Clock Out oval button.
final class ClockOutRequested extends ClockEvent {
  const ClockOutRequested();
}

/// User toggled the alarm switch.
final class AlarmToggled extends ClockEvent {
  final bool enabled;
  const AlarmToggled({required this.enabled});
}

/// User edited their clock-in time manually.
final class ClockInTimeEdited extends ClockEvent {
  final DateTime newTime;
  const ClockInTimeEdited(this.newTime);
}

/// User explicitly tapped "Stop the Alarm" button
final class AlarmStopRequested extends ClockEvent {
  const AlarmStopRequested();
}

/// Internal event fired when an alert (sound or vibration alarm) starts ringing.
final class AlertFired extends ClockEvent {
  final int id;
  const AlertFired(this.id);
}

/// Periodic tick emitted every second while clocked in.
final class ClockTicked extends ClockEvent {
  const ClockTicked();
}
