import 'package:clock_app/core/utils/duration_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DurationFormatter.remaining', () {
    test('hours and minutes', () {
      expect(DurationFormatter.remaining(const Duration(hours: 1, minutes: 31)),
          '1 hour 31 min');
      expect(DurationFormatter.remaining(const Duration(hours: 7, minutes: 59)),
          '7 hours 59 min');
    });

    test('whole hours drop the minutes', () {
      expect(DurationFormatter.remaining(const Duration(hours: 2)), '2 hours');
      expect(DurationFormatter.remaining(const Duration(hours: 1)), '1 hour');
      expect(DurationFormatter.remaining(const Duration(hours: 8)), '8 hours');
    });

    test('under an hour is just minutes', () {
      expect(DurationFormatter.remaining(const Duration(minutes: 31)), '31 min');
      expect(DurationFormatter.remaining(const Duration(minutes: 1, seconds: 30)),
          '2 min');
    });

    test('rounds UP to the minute, so it never says 0 min with time left', () {
      expect(
          DurationFormatter.remaining(
              const Duration(hours: 1, minutes: 30, seconds: 1)),
          '1 hour 31 min');
      expect(
          DurationFormatter.remaining(
              const Duration(hours: 1, minutes: 30, seconds: 59, milliseconds: 900)),
          '1 hour 31 min');
      expect(
          DurationFormatter.remaining(const Duration(hours: 2, seconds: 1)),
          '2 hours 1 min');
    });

    test('the last minute counts seconds', () {
      expect(DurationFormatter.remaining(const Duration(seconds: 59)), '59 sec');
      expect(DurationFormatter.remaining(const Duration(seconds: 1)), '1 sec');
      expect(DurationFormatter.remaining(const Duration(seconds: 60)), '1 min');
    });

    test('nothing left', () {
      expect(DurationFormatter.remaining(Duration.zero), '0 min');
      expect(DurationFormatter.remaining(const Duration(minutes: -5)), '0 min');
    });
  });

  group('DurationFormatter.nextAlarm', () {
    test('minutes and seconds, as in Figma', () {
      expect(
          DurationFormatter.nextAlarm(const Duration(minutes: 30, seconds: 15)),
          '30 min 15sec');
      expect(DurationFormatter.nextAlarm(const Duration(minutes: 5)),
          '5 min 0sec');
    });

    test('under a minute is just seconds', () {
      expect(DurationFormatter.nextAlarm(const Duration(seconds: 45)), '45sec');
      expect(DurationFormatter.nextAlarm(Duration.zero), '0sec');
    });

    test('an hour or more drops the seconds', () {
      expect(
          DurationFormatter.nextAlarm(
              const Duration(hours: 1, minutes: 5, seconds: 30)),
          '1 hour 5 min');
      expect(DurationFormatter.nextAlarm(const Duration(hours: 2)), '2 hours');
    });

    test('never negative', () {
      expect(DurationFormatter.nextAlarm(const Duration(seconds: -3)), '0sec');
    });
  });
}
