import '../../core/constants/app_constants.dart';

/// Where the user stands on the remote-day track: the remote days of this week
/// (the user's setting, one by default), Sunday to Saturday.
///
/// The comet travels as days are used up, like the vacation one: the start of
/// the track is every day still there, the end is every day used. It starts
/// again when a new week begins.
class RemoteStatus {
  /// Remote days this week (the weekly allowance).
  final int daysAvailable;

  /// Days not yet taken this week.
  final int daysLeft;

  const RemoteStatus({required this.daysAvailable, required this.daysLeft});

  /// The status for [takenDays] already taken this week out of [weeklyDays]
  /// (never fewer than none left).
  factory RemoteStatus.fromTaken({
    required int takenDays,
    int weeklyDays = AppConstants.remoteDaysPerWeek,
  }) =>
      RemoteStatus(
        daysAvailable: weeklyDays,
        daysLeft: (weeklyDays - takenDays).clamp(0, weeklyDays),
      );

  /// At least one remote day is still free this week.
  bool get available => daysLeft > 0;

  /// 0 (nothing taken yet) … 1 (every day taken): the share already used,
  /// `1 - days left / days available`. With no remote days at all the comet
  /// sits at the end.
  double get progress => daysAvailable <= 0
      ? 1
      : (1 - daysLeft / daysAvailable).clamp(0.0, 1.0);
}

/// The Sunday that starts the week containing [day] (time of day dropped).
/// The week runs Sunday to Saturday, like the calendar grid.
DateTime startOfWeekSunday(DateTime day) {
  // DateTime.weekday is Monday = 1 … Sunday = 7, so Sunday % 7 = 0.
  return DateTime(day.year, day.month, day.day - day.weekday % 7);
}

/// Remote days: [weeklyDays] a week, minus the remote days logged in the week
/// that contains [now]. [remoteDays] are the dates of every logged remote day;
/// the time of day does not matter.
RemoteStatus remoteStatus({
  required Iterable<DateTime> remoteDays,
  required DateTime now,
  int weeklyDays = AppConstants.remoteDaysPerWeek,
}) {
  final weekStart = startOfWeekSunday(now);
  final nextWeekStart =
      DateTime(weekStart.year, weekStart.month, weekStart.day + 7);
  final taken = remoteDays.where((d) {
    final day = DateTime(d.year, d.month, d.day);
    return !day.isBefore(weekStart) && day.isBefore(nextWeekStart);
  }).length;
  return RemoteStatus.fromTaken(takenDays: taken, weeklyDays: weeklyDays);
}
