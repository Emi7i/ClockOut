abstract final class DurationFormatter {
  static String _hours(int h) => h == 1 ? '1 hour' : '$h hours';

  /// e.g. "1 hour 31 min", rounded up to the minute; the last minute counts
  /// seconds.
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

  /// e.g. "30 min 15sec"; an hour or more drops the seconds.
  static String nextAlarm(Duration d) {
    final total = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = total ~/ 3600;
    final m = total % 3600 ~/ 60;
    final s = total % 60;
    if (h > 0) return m == 0 ? _hours(h) : '${_hours(h)} $m min';
    if (m > 0) return '$m min ${s}sec';
    return '${s}sec';
  }

  /// A time-bank balance in words, with a minus sign (U+2212) when overdrawn.
  static String balance(Duration d) {
    final total = d.abs().inMinutes;
    if (total == 0) return '0 minutes';
    final h = total ~/ 60;
    final m = total % 60;
    final parts = [
      if (h > 0) h == 1 ? '1 hour' : '$h hours',
      if (m > 0) m == 1 ? '1 minute' : '$m minutes',
    ];
    return '${d.isNegative ? '−' : ''}${parts.join(' ')}';
  }

  /// The balance short enough for a row, e.g. "2h 3m".
  static String balanceShort(Duration d) {
    final total = d.abs().inMinutes;
    if (total == 0) return '0m';
    final h = total ~/ 60;
    final m = total % 60;
    final parts = [if (h > 0) '${h}h', if (m > 0) '${m}m'];
    return '${d.isNegative ? '−' : ''}${parts.join(' ')}';
  }
}
