import 'package:clock_app/core/constants/app_constants.dart';
import 'package:clock_app/domain/entities/log_entry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const shift = Duration(hours: 8);
  final day = DateTime(2026, 11, 25);

  LogEntry remote({DateTime? clockedIn, DateTime? clockedOut}) =>
      LogEntry.manual(
        type: LogType.remote,
        day: day,
        clockedIn: clockedIn,
        clockedOut: clockedOut,
        shiftDuration: shift,
      );

  test('a remote day is a regular 8 h shift with the remote flag', () {
    final r = remote();
    expect(r.onlineWork, isTrue);
    expect(r.vacation, isFalse);
    expect(r.type, LogType.remote);
    expect(r.duration, shift);
    expect(r.clockedInTime, day.add(AppConstants.remoteDayStart));
    expect(r.clockedOutTime, day.add(AppConstants.remoteDayStart + shift));
  });

  test('its bonus is 0', () {
    expect(remote().bonusTime, Duration.zero);
    expect(remote().status, LogStatus.onTime);
  });

  test('it skips the overtime rule: 9 h typed in is still exactly 8 h', () {
    final r = remote(
      clockedIn: DateTime(2026, 11, 25, 8),
      clockedOut: DateTime(2026, 11, 25, 17),
    );
    expect(r.bonusTime, Duration.zero);
    expect(r.duration, shift);
  });

  test('it skips the early-leave rule: 2 h typed in is still exactly 8 h', () {
    final r = remote(
      clockedIn: DateTime(2026, 11, 25, 8),
      clockedOut: DateTime(2026, 11, 25, 10),
    );
    expect(r.bonusTime, Duration.zero);
    expect(r.duration, shift);
  });

  test('it is stamped at the start of the day, like a vacation', () {
    expect(remote().date, day);
  });

  test('a day can not be both remote and vacation', () {
    expect(
      () => LogEntry(
        date: day,
        bonusTime: Duration.zero,
        userEdited: true,
        onlineWork: true,
        vacation: true,
      ),
      throwsA(isA<AssertionError>()),
    );
    // The type picker can only produce one of them.
    expect(
      LogEntry.manual(type: LogType.vacation, day: day, shiftDuration: shift)
          .onlineWork,
      isFalse,
    );
    expect(remote().vacation, isFalse);
  });

  test('editing a remote day keeps its id', () {
    final edited = LogEntry.manual(
      id: 7,
      type: LogType.remote,
      day: day,
      shiftDuration: shift,
    );
    expect(edited.id, 7);
  });
}
