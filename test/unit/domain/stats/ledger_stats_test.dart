import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:clock_app/domain/stats/ledger_stats.dart';
import 'package:flutter_test/flutter_test.dart';

LogEntry _day(DateTime date, {int bonusMinutes = 0, int? id}) => LogEntry(
      id: id,
      date: date,
      bonusTime: Duration(minutes: bonusMinutes),
      userEdited: false,
      onlineWork: false,
    );

LogEntry _vacation(DateTime date, {bool useBank = false, int? id}) =>
    LogEntry.manual(
      id: id,
      type: LogType.vacation,
      day: date,
      shiftDuration: const Duration(hours: 8),
      useBank: useBank,
    );

LogEntry _remote(DateTime date) => LogEntry.manual(
      type: LogType.remote,
      day: date,
      shiftDuration: const Duration(hours: 8),
    );

void main() {
  group('vacation: 22 days a year, calculated from the logs', () {
    test('no vacation logged: all 22 left', () {
      final s = vacationStatusOf(const [], now: DateTime(2026, 6, 1));
      expect(s.daysAvailable, 22);
      expect(s.daysLeft, 22);
    });

    test('the yearly allowance is the one given (a setting)', () {
      final logs = [
        _vacation(DateTime(2026, 3, 2)),
        _vacation(DateTime(2026, 3, 3)),
      ];
      final now = DateTime(2026, 6, 1);

      final more = vacationStatusOf(logs, now: now, annualDays: 30);
      expect(more.daysAvailable, 30);
      expect(more.daysLeft, 28);
      expect(more.progress, closeTo(2 / 30, 1e-9));

      // Fewer days than were already taken: none left, never below zero.
      final fewer = vacationStatusOf(logs, now: now, annualDays: 1);
      expect(fewer.daysAvailable, 1);
      expect(fewer.daysLeft, 0);
      expect(fewer.progress, 1);
    });

    test('taken = the vacation logs dated in the year', () {
      final logs = [
        _vacation(DateTime(2026, 3, 2)),
        _vacation(DateTime(2026, 3, 3)),
        _vacation(DateTime(2026, 8, 14)),
        _day(DateTime(2026, 3, 4)), // not a vacation
      ];
      expect(vacationDaysTaken(logs, now: DateTime(2026, 11, 24)), 3);
      expect(vacationStatusOf(logs, now: DateTime(2026, 11, 24)).daysLeft, 19);
    });

    test('Dec 31 23:59 still counts; Jan 1 00:00 starts a fresh year', () {
      final logs = [
        _vacation(DateTime(2026, 12, 30)),
        _vacation(DateTime(2026, 12, 31)),
      ];
      final lastMinute =
          vacationStatusOf(logs, now: DateTime(2026, 12, 31, 23, 59));
      expect(lastMinute.daysLeft, 20);

      final newYear = vacationStatusOf(logs, now: DateTime(2027, 1, 1));
      expect(newYear.daysAvailable, 22);
      expect(newYear.daysLeft, 22); // 0 taken again
      expect(newYear.progress, 0);
    });

    test('a vacation planned for next year does not use this year', () {
      final logs = [_vacation(DateTime(2027, 1, 4))];
      expect(vacationDaysTaken(logs, now: DateTime(2026, 12, 31)), 0);
      expect(vacationDaysTaken(logs, now: DateTime(2027, 1, 4)), 1);
    });

    test('unused days do not carry over to the next year', () {
      // 2026: nothing taken (22 unused). 2027 still has exactly 22.
      final logs = [_vacation(DateTime(2027, 2, 1))];
      final s = vacationStatusOf(logs, now: DateTime(2027, 2, 2));
      expect(s.daysAvailable, 22);
      expect(s.daysLeft, 21);
    });

    test('a bank-paid vacation is not one of the 22 days, but costs the bank',
        () {
      final logs = [
        _day(DateTime(2026, 5, 1), bonusMinutes: 600),
        _vacation(DateTime(2026, 5, 4), useBank: true),
        _vacation(DateTime(2026, 5, 5)),
      ];
      expect(vacationDaysTaken(logs, now: DateTime(2026, 5, 6)), 1);
      expect(LogEntry.bankBalance(logs), const Duration(hours: 2));
    });
  });

  group('remote: one day a week, Sunday to Saturday', () {
    // 2026-11-22 is a Sunday, 2026-11-28 a Saturday.
    test('no remote day logged this week: available', () {
      expect(remoteStatusOf(const [], now: DateTime(2026, 11, 24)).available,
          isTrue);
    });

    test('the weekly allowance is the one given (a setting)', () {
      final logs = [
        _remote(DateTime(2026, 11, 23)),
        _remote(DateTime(2026, 11, 25)),
        _remote(DateTime(2026, 11, 15)), // last week: not counted
      ];
      final now = DateTime(2026, 11, 26);

      final three = remoteStatusOf(logs, now: now, weeklyDays: 3);
      expect(three.daysAvailable, 3);
      expect(three.daysLeft, 1);
      expect(three.progress, closeTo(2 / 3, 1e-9));

      // Fewer allowed than taken: none left, never below zero.
      final one = remoteStatusOf(logs, now: now, weeklyDays: 1);
      expect(one.daysLeft, 0);

      // Next Sunday gives every day back.
      final nextWeek =
          remoteStatusOf(logs, now: DateTime(2026, 11, 29), weeklyDays: 3);
      expect(nextWeek.daysLeft, 3);
    });

    test('a remote day in the week uses it up', () {
      final logs = [_remote(DateTime(2026, 11, 25))];
      expect(
          remoteStatusOf(logs, now: DateTime(2026, 11, 24)).available, isFalse);
      expect(remoteDaysTaken(logs, now: DateTime(2026, 11, 24)), 1);
    });

    test('Saturday 23:59 is still the week; Sunday 00:00 gives it back', () {
      final logs = [_remote(DateTime(2026, 11, 24))];
      expect(
          remoteStatusOf(logs, now: DateTime(2026, 11, 28, 23, 59)).available,
          isFalse);
      expect(
          remoteStatusOf(logs, now: DateTime(2026, 11, 29)).available, isTrue);
    });

    test('a remote day on the Sunday or the Saturday belongs to its week', () {
      final sunday = [_remote(DateTime(2026, 11, 22))];
      expect(remoteStatusOf(sunday, now: DateTime(2026, 11, 22)).available,
          isFalse);
      // The Saturday before is the previous week.
      expect(remoteStatusOf(sunday, now: DateTime(2026, 11, 21)).available,
          isTrue);

      final saturday = [_remote(DateTime(2026, 11, 28))];
      expect(remoteStatusOf(saturday, now: DateTime(2026, 11, 22)).available,
          isFalse);
      expect(remoteStatusOf(saturday, now: DateTime(2026, 11, 29)).available,
          isTrue);
    });

    test('a week across the new year: Dec 31 and Jan 1 share a week', () {
      // 2026-12-31 is a Thursday; the week runs 12-27 .. 2027-01-02.
      final logs = [_remote(DateTime(2026, 12, 31))];
      expect(
          remoteStatusOf(logs, now: DateTime(2027, 1, 1)).available, isFalse);
      expect(
          remoteStatusOf(logs, now: DateTime(2027, 1, 3)).available, isTrue);
    });

    test('unused remote days do not carry over: still just one this week', () {
      expect(remoteStatusOf(const [], now: DateTime(2026, 11, 24)).available,
          isTrue);
      expect(remoteDaysTaken(const [], now: DateTime(2026, 11, 24)), 0);
    });
  });

  group('total bonus earned', () {
    test('only the positive bonuses are added up', () {
      final logs = [
        _day(DateTime(2026, 11, 1), bonusMinutes: 90),
        _day(DateTime(2026, 11, 2), bonusMinutes: -30),
        _day(DateTime(2026, 11, 3), bonusMinutes: 30),
        _day(DateTime(2026, 11, 4)),
        _vacation(DateTime(2026, 11, 5), useBank: true),
      ];
      expect(totalBonusEarned(logs), const Duration(hours: 2));
      // The bank also has the losses: +90 -30 +30 -480.
      expect(LogEntry.bankBalance(logs), const Duration(minutes: -390));
    });

    test('nothing earned yet', () {
      expect(totalBonusEarned(const []), Duration.zero);
    });
  });

  group('a past day can be edited and every figure follows', () {
    test('turning a worked day into a vacation moves bank and year count', () {
      final now = DateTime(2026, 11, 24);
      final other = _day(DateTime(2026, 3, 11), bonusMinutes: 60, id: 2);
      var logs = [
        _day(DateTime(2026, 3, 10), bonusMinutes: 120, id: 1),
        other,
      ];
      expect(LogEntry.bankBalance(logs), const Duration(hours: 3));
      expect(vacationDaysTaken(logs, now: now), 0);

      // Edit the March 10 day into a vacation (same id, replaced row).
      logs = [_vacation(DateTime(2026, 3, 10), id: 1), other];
      expect(LogEntry.bankBalance(logs), const Duration(hours: 1));
      expect(vacationDaysTaken(logs, now: now), 1);
    });

    test('moving a vacation into another year changes that year, not this',
        () {
      final logs = [_vacation(DateTime(2026, 3, 10))];
      expect(vacationDaysTaken(logs, now: DateTime(2026, 6, 1)), 1);
      final moved = [_vacation(DateTime(2027, 3, 10))];
      expect(vacationDaysTaken(moved, now: DateTime(2026, 6, 1)), 0);
      expect(vacationDaysTaken(moved, now: DateTime(2027, 6, 1)), 1);
    });

    test('editing a remote day to another week gives this week back', () {
      final now = DateTime(2026, 11, 24);
      expect(
          remoteStatusOf([_remote(DateTime(2026, 11, 24))], now: now).available,
          isFalse);
      expect(
          remoteStatusOf([_remote(DateTime(2026, 11, 17))], now: now).available,
          isTrue);
    });
  });
}
