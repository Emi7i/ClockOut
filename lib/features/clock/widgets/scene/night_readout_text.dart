import '../../../../domain/tracks/bonus_track.dart';
import '../../../../domain/tracks/remote_track.dart';
import '../../../../domain/tracks/vacation_track.dart';
import 'night_track_values.dart';

/// The words shown for the Night bodies. Pure functions, no widgets.

/// The short label under each body (one or two words).
String nightBodyLabel(NightBody body) => switch (body) {
      NightBody.vacation => 'Vacation',
      NightBody.remote => 'Remote',
      NightBody.bonus => 'Bonus',
    };

/// What the Night screen says about the selected body, in up to three lines:
/// a [title], then the [value] (drawn in the body's colour) and, for the
/// remote day, a [note] under it.
class NightStatText {
  final String title;
  final String value;
  final String? note;

  const NightStatText({required this.title, required this.value, this.note});
}

/// "Vacation days:" / "14/22": days not yet taken this year over the fixed
/// yearly allowance.
NightStatText vacationStat(VacationStatus s) => NightStatText(
      title: 'Vacation days:',
      value: '${s.daysLeft}/${s.daysAvailable}',
    );

/// "Remote:" / "1/1" / "left this week": the weekly remote day is free (1) or
/// already used (0).
NightStatText remoteStat(RemoteStatus s) => NightStatText(
      title: 'Remote:',
      value: '${s.available ? 1 : 0}/1',
      note: 'left this week',
    );

/// "Bonus earned:" / "2 hours 3 minutes": the time bank's balance (the same
/// number the moon and the calendar show).
NightStatText bonusStat(BonusStatus s) => NightStatText(
      title: 'Bonus earned:',
      value: formatBonus(s.balance),
    );

/// "2 hours 3 minutes", "1 hour", "45 minutes", "1 minute", "0 minutes"; a
/// minus sign in front for an overdrawn bank ("−1 hour 30 minutes").
String formatBonus(Duration d) {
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

/// The text for [body] given the current [values].
NightStatText nightStat(NightBody body, NightTrackValues values) =>
    switch (body) {
      NightBody.vacation => vacationStat(values.vacation),
      NightBody.remote => remoteStat(values.remote),
      NightBody.bonus => bonusStat(values.bonus),
    };
