part of 'clock_bloc.dart';

sealed class ClockEvent {
  const ClockEvent();
}

final class ClockStarted extends ClockEvent {
  const ClockStarted();
}

/// With a log already on today the bloc does not start the shift but sets
/// [ClockIdle.conflictingLog]; [confirmedReplace] says the user agreed to
/// replace it.
final class ClockInRequested extends ClockEvent {
  final bool confirmedReplace;
  const ClockInRequested({this.confirmedReplace = false});
}

final class ClockInConflictDismissed extends ClockEvent {
  const ClockInConflictDismissed();
}

final class ClockOutRequested extends ClockEvent {
  const ClockOutRequested();
}

final class AlarmToggled extends ClockEvent {
  final bool enabled;
  const AlarmToggled({required this.enabled});
}

final class ClockInTimeEdited extends ClockEvent {
  final DateTime newTime;
  const ClockInTimeEdited(this.newTime);
}

final class AlarmStopRequested extends ClockEvent {
  const AlarmStopRequested();
}

final class AlertFired extends ClockEvent {
  final int id;
  const AlertFired(this.id);
}

final class ClockTicked extends ClockEvent {
  const ClockTicked();
}
