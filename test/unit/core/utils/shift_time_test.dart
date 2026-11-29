import 'package:clock_app/core/utils/shift_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 11, 24, 8, 0); // the shift ends at 16:00
  const repeat = Duration(minutes: 15);

  DateTime next(DateTime now, {Duration every = repeat}) => nextAlarmAfter(
        clockedInAt: start,
        now: now,
        repeatEvery: every,
      );

  group('nextAlarmAfter', () {
    test('while the shift runs, the next alarm is its end', () {
      expect(next(DateTime(2026, 11, 24, 9)), DateTime(2026, 11, 24, 16));
      expect(next(DateTime(2026, 11, 24, 15, 59, 59)), DateTime(2026, 11, 24, 16));
    });

    test('after the end, every repeat is strictly in the future', () {
      expect(next(DateTime(2026, 11, 24, 16, 0, 1)),
          DateTime(2026, 11, 24, 16, 15));
      expect(next(DateTime(2026, 11, 24, 16, 14, 59)),
          DateTime(2026, 11, 24, 16, 15));
      expect(next(DateTime(2026, 11, 24, 16, 15)),
          DateTime(2026, 11, 24, 16, 30));
      expect(next(DateTime(2026, 11, 24, 17, 7)),
          DateTime(2026, 11, 24, 17, 15));
    });

    test('at the exact end the first repeat is a delay later', () {
      expect(next(DateTime(2026, 11, 24, 16)), DateTime(2026, 11, 24, 16, 15));
    });

    test('a shift forgotten for days still has a next alarm', () {
      final n = next(DateTime(2026, 11, 27, 10, 3));
      expect(n.isAfter(DateTime(2026, 11, 27, 10, 3)), isTrue);
      expect(n.difference(DateTime(2026, 11, 27, 10, 3)) <= repeat, isTrue);
      // Always on the repeat grid that starts at the end of the shift.
      expect(n.difference(DateTime(2026, 11, 24, 16)).inMinutes % 15, 0);
    });

    test('a repeat of zero never loops: it just gives the end of the shift', () {
      expect(next(DateTime(2026, 11, 24, 17), every: Duration.zero),
          DateTime(2026, 11, 24, 16));
    });

    test('the shift length can be told', () {
      expect(
        nextAlarmAfter(
          clockedInAt: start,
          now: DateTime(2026, 11, 24, 9),
          repeatEvery: repeat,
          shiftLength: const Duration(hours: 4),
        ),
        DateTime(2026, 11, 24, 12),
      );
    });
  });

  group('pickedStartTime', () {
    final now = DateTime(2026, 11, 24, 15, 30);

    test('an earlier time is today', () {
      expect(pickedStartTime(7, 45, now), DateTime(2026, 11, 24, 7, 45));
      expect(pickedStartTime(15, 30, now), DateTime(2026, 11, 24, 15, 30));
    });

    test('a time that has not come yet today was yesterday', () {
      expect(pickedStartTime(22, 0, now), DateTime(2026, 11, 23, 22, 0));
      expect(pickedStartTime(15, 31, now), DateTime(2026, 11, 23, 15, 31));
    });

    test('works across a month boundary', () {
      expect(pickedStartTime(23, 0, DateTime(2026, 12, 1, 0, 30)),
          DateTime(2026, 11, 30, 23, 0));
    });
  });
}
