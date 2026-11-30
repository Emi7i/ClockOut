import 'package:flutter_test/flutter_test.dart';
import 'package:clock_app/domain/tracks/vacation_track.dart';

void main() {
  test('a fresh year: all 22 days left, the comet at the start', () {
    final s = vacationStatus(takenDays: 0);
    expect(s.daysAvailable, 22);
    expect(s.daysLeft, 22);
    expect(s.progress, 0);
  });

  test('progress = the share used = 1 - days left / days available', () {
    final s = vacationStatus(takenDays: 8);
    expect(s.daysLeft, 14);
    expect(s.progress, closeTo(1 - 14 / 22, 1e-12));
    expect(s.progress, closeTo(8 / 22, 1e-12));
  });

  test('every day taken: the comet is at the end', () {
    final s = vacationStatus(takenDays: 22);
    expect(s.daysLeft, 0);
    expect(s.progress, 1);
  });

  test('one day left is just short of the end', () {
    final s = vacationStatus(takenDays: 21);
    expect(s.daysLeft, 1);
    expect(s.progress, closeTo(21 / 22, 1e-12));
  });

  test('taking more days than available never goes past the end', () {
    final s = vacationStatus(takenDays: 30);
    expect(s.daysLeft, 0);
    expect(s.progress, 1);
  });

  test('the allowance can be overridden', () {
    final s = vacationStatus(takenDays: 5, annualDays: 25);
    expect(s.daysAvailable, 25);
    expect(s.progress, closeTo(5 / 25, 1e-12));
  });
}
