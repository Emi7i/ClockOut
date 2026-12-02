import '../../bloc/night_stats_cubit.dart';
import '../../../../domain/tracks/bonus_track.dart';
import '../../../../domain/tracks/remote_track.dart';
import '../../../../domain/tracks/vacation_track.dart';

enum NightBody { vacation, remote, bonus }

/// The comets travel as allowances are USED UP, the moon as bonus hours are
/// EARNED. Each status comes from `lib/domain/tracks/`.
class NightTrackValues {
  final VacationStatus vacation;

  final RemoteStatus remote;

  final BonusStatus bonus;

  const NightTrackValues({
    required this.vacation,
    required this.remote,
    required this.bonus,
  });

  factory NightTrackValues.fromStats(NightStatsState stats) => NightTrackValues(
        vacation: stats.vacation,
        remote: stats.remote,
        bonus: bonusStatus(stats.bank),
      );

  double progressOf(NightBody body) => switch (body) {
        NightBody.vacation => vacation.progress,
        NightBody.remote => remote.progress,
        NightBody.bonus => bonus.progress,
      };
}
