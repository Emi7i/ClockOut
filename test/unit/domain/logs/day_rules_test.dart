import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/logs/day_rules.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry logOn(DateTime date, {int? id}) => LogEntry(
      id: id,
      date: date,
      bonusTime: Duration.zero,
      userEdited: false,
      onlineWork: false,
    );

void main() {
  group('isSameDay', () {
    test('ignores the time of day', () {
      expect(isSameDay(DateTime(2026, 11, 24, 0, 0), DateTime(2026, 11, 24, 23, 59)),
          isTrue);
    });
    test('different days, months and years differ', () {
      expect(isSameDay(DateTime(2026, 11, 24), DateTime(2026, 11, 25)), isFalse);
      expect(isSameDay(DateTime(2026, 11, 24), DateTime(2026, 10, 24)), isFalse);
      expect(isSameDay(DateTime(2026, 11, 24), DateTime(2025, 11, 24)), isFalse);
    });
  });

  group('logOnDay', () {
    test('finds the day\'s log whatever the time stamp on it', () {
      final logs = [
        logOn(DateTime(2026, 11, 23, 8), id: 1),
        logOn(DateTime(2026, 11, 24, 7, 58), id: 2),
      ];
      expect(logOnDay(logs, DateTime(2026, 11, 24, 15))!.id, 2);
    });
    test('null when the day has none', () {
      expect(logOnDay([logOn(DateTime(2026, 11, 23))], DateTime(2026, 11, 24)),
          isNull);
      expect(logOnDay(const [], DateTime(2026, 11, 24)), isNull);
    });
  });

  group('grace period', () {
    final inAt = DateTime(2026, 11, 24, 9);
    bool within(Duration ran, {Duration? grace}) => grace == null
        ? isWithinGracePeriod(clockedInAt: inAt, clockedOutAt: inAt.add(ran))
        : isWithinGracePeriod(
            clockedInAt: inAt,
            clockedOutAt: inAt.add(ran),
            gracePeriod: grace,
          );

    test('the constant is 10 minutes', () {
      expect(AppConstants.clockOutGracePeriod, const Duration(minutes: 10));
    });
    test('an instant clock-out is within it', () {
      expect(within(Duration.zero), isTrue);
    });
    test('9 min 59 s is within it', () {
      expect(within(const Duration(minutes: 9, seconds: 59)), isTrue);
    });
    test('exactly 10 minutes is kept', () {
      expect(within(const Duration(minutes: 10)), isFalse);
    });
    test('longer shifts are kept', () {
      expect(within(const Duration(minutes: 10, seconds: 1)), isFalse);
      expect(within(const Duration(hours: 8)), isFalse);
    });
    test('a custom grace period is honoured', () {
      expect(within(const Duration(minutes: 20), grace: const Duration(minutes: 30)),
          isTrue);
      expect(within(const Duration(minutes: 20), grace: const Duration(minutes: 5)),
          isFalse);
    });
  });
}
