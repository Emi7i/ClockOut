/// ─────────────────────────────────────────────────────────────
///  DURATION FORMATTER
///  How the running-shift screen words a length of time.
/// ─────────────────────────────────────────────────────────────
abstract final class DurationFormatter {
  static String _hours(int h) => h == 1 ? '1 hour' : '$h hours';

  /// Time left in the shift: "1 hour 31 min", "2 hours", "31 min". Rounded UP
  /// to the minute (it never says "0 min" while time is left); the last minute
  /// counts seconds ("45 sec").
  static String remaining(Duration d) {
    final seconds = d.inSeconds;
    if (seconds <= 0) return '0 min';
    if (seconds < 60) return '$seconds sec';
    final minutes = (seconds + 59) ~/ 60;
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? _hours(h) : '${_hours(h)} $m min';
  }

  /// Time to the next alarm: "30 min 15sec", "45sec"; an hour or more drops
  /// the seconds ("1 hour 5 min").
  static String nextAlarm(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = total % 3600 ~/ 60;
    final s = total % 60;
    if (h > 0) return m == 0 ? _hours(h) : '${_hours(h)} $m min';
    if (m > 0) return '$m min ${s}sec';
    return '${s}sec';
  }
}
