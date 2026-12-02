import '../../../../core/utils/duration_formatter.dart';
import '../../../../domain/tracks/bonus_track.dart';
import '../../../../domain/tracks/remote_track.dart';
import '../../../../domain/tracks/vacation_track.dart';
import 'night_track_values.dart';

/// The words shown for the Night bodies. Pure functions.

String nightBodyLabel(NightBody body) => switch (body) {
      NightBody.vacation => 'Vacation',
      NightBody.remote => 'Remote',
      NightBody.bonus => 'Bonus',
    };

class NightStatText {
  final String title;
  final String value;
  final String? note;

  const NightStatText({required this.title, required this.value, this.note});
}

NightStatText vacationStat(VacationStatus s) => NightStatText(
      title: 'Vacation days:',
      value: '${s.daysLeft}/${s.daysAvailable}',
    );

NightStatText remoteStat(RemoteStatus s) => NightStatText(
      title: 'Remote:',
      value: '${s.daysLeft}/${s.daysAvailable}',
      note: 'left this week',
    );

NightStatText bonusStat(BonusStatus s) => NightStatText(
      title: 'Bonus earned:',
      value: formatBonus(s.balance),
    );

String formatBonus(Duration d) => DurationFormatter.balance(d);

NightStatText nightStat(NightBody body, NightTrackValues values) =>
    switch (body) {
      NightBody.vacation => vacationStat(values.vacation),
      NightBody.remote => remoteStat(values.remote),
      NightBody.bonus => bonusStat(values.bonus),
    };
