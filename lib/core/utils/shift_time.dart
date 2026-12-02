import '../constants/constants.dart';

/// Works from the clock alone, so it is right after an app restart (the bloc
/// only remembers the next alarm while alive).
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

/// A time of day picked while a shift runs: today, or yesterday if that would
/// lie in the future.
DateTime pickedStartTime(int hour, int minute, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  return today.isAfter(now) ? today.subtract(const Duration(days: 1)) : today;
}
