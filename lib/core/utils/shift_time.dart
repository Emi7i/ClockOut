import '../constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  SHIFT TIME
///  Pure date maths for a running shift. [now] is always passed in.
/// ─────────────────────────────────────────────────────────────

/// When the next alarm rings for a shift that started at [clockedInAt]: the
/// end of the shift while it is still running, then every [repeatEvery] after
/// it, always strictly in the future. The same schedule `ClockBloc` sets up,
/// worked out from the clock alone, so it is right straight after an app
/// restart (the bloc only remembers the next alarm while it is alive).
DateTime nextAlarmAfter({
  required DateTime clockedInAt,
  required DateTime now,
  required Duration repeatEvery,
  Duration shiftLength = AppConstants.shiftDuration,
}) {
  final end = clockedInAt.add(shiftLength);
  if (now.isBefore(end) || repeatEvery <= Duration.zero) return end;
  final repeats = now.difference(end).inMicroseconds ~/
          repeatEvery.inMicroseconds +
      1;
  return end.add(repeatEvery * repeats);
}

/// The clock-in time for a time of day picked while a shift runs: that time
/// TODAY, or yesterday when it would lie in the future (a shift that began
/// before midnight).
DateTime pickedStartTime(int hour, int minute, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  return today.isAfter(now) ? today.subtract(const Duration(days: 1)) : today;
}
