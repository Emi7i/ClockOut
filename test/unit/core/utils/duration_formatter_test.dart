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

  group('DurationFormatter.balance', () {
    test('hours and minutes, singular and plural', () {
      expect(DurationFormatter.balance(const Duration(hours: 2, minutes: 3)),
          '2 hours 3 minutes');
      expect(DurationFormatter.balance(const Duration(hours: 1, minutes: 1)),
          '1 hour 1 minute');
      expect(DurationFormatter.balance(const Duration(hours: 1)), '1 hour');
      expect(DurationFormatter.balance(const Duration(minutes: 45)),
          '45 minutes');
    });

    test('nothing, even for a few seconds either side of zero', () {
      expect(DurationFormatter.balance(Duration.zero), '0 minutes');
      expect(DurationFormatter.balance(const Duration(seconds: -30)),
          '0 minutes');
    });

    test('an overdrawn bank gets a real minus sign (U+2212)', () {
      expect(DurationFormatter.balance(const Duration(minutes: -90)),
          '−1 hour 30 minutes');
    });
  });

  group('DurationFormatter.balanceShort', () {
    test('compact hours and minutes', () {
      expect(DurationFormatter.balanceShort(const Duration(hours: 2, minutes: 3)),
          '2h 3m');
      expect(DurationFormatter.balanceShort(const Duration(hours: 1)), '1h');
      expect(DurationFormatter.balanceShort(const Duration(minutes: 45)), '45m');
      expect(DurationFormatter.balanceShort(Duration.zero), '0m');
    });

    test('overdrawn', () {
      expect(DurationFormatter.balanceShort(const Duration(minutes: -90)),
          '−1h 30m');
      expect(DurationFormatter.balanceShort(const Duration(hours: -123, minutes: -45)),
          '−123h 45m');
    });
  });
}
