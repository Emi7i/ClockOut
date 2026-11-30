import 'package:flutter_test/flutter_test.dart';
import 'package:clock_app/domain/tracks/bonus_track.dart';
import 'package:clock_app/domain/tracks/remote_track.dart';
import 'package:clock_app/domain/tracks/vacation_track.dart';
import 'package:clock_app/features/clock/widgets/scene/night_readout_text.dart';
import 'package:clock_app/features/clock/widgets/scene/night_track_values.dart';

void main() {
  test('labels are one or two words', () {
    expect(nightBodyLabel(NightBody.vacation), 'Vacation');
    expect(nightBodyLabel(NightBody.remote), 'Remote');
    expect(nightBodyLabel(NightBody.bonus), 'Bonus');
  });

  group('vacation', () {
    test('"Vacation days:" 14/22', () {
      final s = vacationStat(vacationStatus(takenDays: 8));
      expect(s.title, 'Vacation days:');
      expect(s.value, '14/22');
      expect(s.note, isNull);
    });
    test('nothing left', () {
      expect(vacationStat(vacationStatus(takenDays: 22)).value, '0/22');
    });
  });

  group('remote', () {
    test('available: "Remote:" 1/1 "left this week"', () {
      final s = remoteStat(const RemoteStatus(daysAvailable: 1, daysLeft: 1));
      expect(s.title, 'Remote:');
      expect(s.value, '1/1');
      expect(s.note, 'left this week');
    });
    test('several days a week: left over the allowance', () {
      expect(
          remoteStat(const RemoteStatus(daysAvailable: 3, daysLeft: 2)).value,
          '2/3');
    });
    test('used', () {
      expect(remoteStat(const RemoteStatus(daysAvailable: 1, daysLeft: 0)).value, '0/1');
    });
  });

  group('bonus', () {
    test('"Bonus earned:" and the bank in words', () {
      final s = bonusStat(bonusStatus(const Duration(hours: 2, minutes: 3)));
      expect(s.title, 'Bonus earned:');
      expect(s.value, '2 hours 3 minutes');
      expect(s.note, isNull);
    });
  });

  group('formatBonus', () {
    test('hours and minutes, singular and plural', () {
      expect(formatBonus(const Duration(hours: 2, minutes: 3)),
          '2 hours 3 minutes');
      expect(formatBonus(const Duration(hours: 1)), '1 hour');
      expect(formatBonus(const Duration(hours: 11)), '11 hours');
      expect(formatBonus(const Duration(hours: 8, minutes: 10)),
          '8 hours 10 minutes');
      expect(formatBonus(const Duration(hours: 1, minutes: 1)),
          '1 hour 1 minute');
      expect(formatBonus(const Duration(minutes: 45)), '45 minutes');
      expect(formatBonus(const Duration(minutes: 1)), '1 minute');
    });

    test('an empty bank', () {
      expect(formatBonus(Duration.zero), '0 minutes');
      // Seconds are not shown, and no minus sign for "nothing".
      expect(formatBonus(const Duration(seconds: -30)), '0 minutes');
    });

    test('an overdrawn bank has a minus sign', () {
      expect(formatBonus(const Duration(minutes: -90)), '−1 hour 30 minutes');
      expect(formatBonus(const Duration(hours: -3)), '−3 hours');
    });
  });

  test('nightStat picks the right text for each body', () {
    final values = NightTrackValues(
      vacation: vacationStatus(takenDays: 8),
      remote: const RemoteStatus(daysAvailable: 1, daysLeft: 1),
      bonus: bonusStatus(const Duration(hours: 11)),
    );
    expect(nightStat(NightBody.vacation, values).value, '14/22');
    expect(nightStat(NightBody.remote, values).value, '1/1');
    expect(nightStat(NightBody.bonus, values).value, '11 hours');
    expect(values.progressOf(NightBody.remote), 0);
  });
}
