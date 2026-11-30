import 'package:flutter_test/flutter_test.dart';
import 'package:clock_app/domain/tracks/remote_track.dart';
import 'package:clock_app/domain/tracks/vacation_track.dart';
import 'package:clock_app/features/clock/bloc/night_stats_cubit.dart';
import 'package:clock_app/features/clock/widgets/scene/night_track_values.dart';
import 'package:clock_app/features/clock/widgets/scene/orbit_paths.dart';

Offset pointAt(OrbitCurve c, double fraction) {
  final m = c.toPath(1).computeMetrics().first;
  return m.getTangentForOffset(m.length * fraction)!.position;
}

void main() {
  group('orbit paths match the Figma joints (solid meets dashed)', () {
    // Figma "Paths" frame: joint points, in design pixels.
    test('top orbit', () {
      final p = pointAt(OrbitCurves.top, OrbitCurves.topFigma);
      expect((p - const Offset(205.5, 145.744)).distance, lessThan(1.5));
    });
    test('middle orbit', () {
      final p = pointAt(OrbitCurves.middle, OrbitCurves.middleFigma);
      expect((p - const Offset(269.658, 282.917)).distance, lessThan(1.5));
    });
    test('bottom orbit', () {
      final p = pointAt(OrbitCurves.bottom, OrbitCurves.bottomFigma);
      expect((p - const Offset(113.945, 410.368)).distance, lessThan(1.5));
    });
  });

  test('the orbits scale with the screen', () {
    final one = OrbitCurves.top.toPath(1).computeMetrics().first.length;
    final two = OrbitCurves.top.toPath(2).computeMetrics().first.length;
    expect(two, closeTo(one * 2, one * 0.005)); // metric flattening tolerance
  });

  group('padding keeps the bodies on screen', () {
    test('a stat of 0 is the padding from the start, 1 the same from the end',
        () {
      expect(trackFraction(0), OrbitCurves.trackPadding);
      expect(trackFraction(1), 1 - OrbitCurves.trackPadding);
      expect(trackFraction(0.5), 0.5);
    });

    test('the padding is 1 h of the 8 h bonus track', () {
      expect(OrbitCurves.trackPadding, 1 / 8);
    });

    test('is monotonic and clamps stats outside 0..1', () {
      var last = -1.0;
      for (var i = 0; i <= 20; i++) {
        final f = trackFraction(i / 20);
        expect(f, greaterThan(last));
        last = f;
      }
      expect(trackFraction(-1), trackFraction(0));
      expect(trackFraction(2), trackFraction(1));
    });

    test('at both ends every body is well inside the screen', () {
      for (final curve in [
        OrbitCurves.top,
        OrbitCurves.middle,
        OrbitCurves.bottom,
      ]) {
        for (final stat in [0.0, 1.0]) {
          final p = pointAt(curve, trackFraction(stat));
          expect(p.dx, inInclusiveRange(30, 388 - 30),
              reason: 'stat $stat on an orbit starting at ${curve.start}');
        }
      }
    });

    test('a custom padding is honoured', () {
      expect(trackFraction(0, padding: 0), 0);
      expect(trackFraction(1, padding: 0), 1);
      expect(trackFraction(0.5, padding: 0.2), 0.5);
      expect(trackFraction(1, padding: 0.2), closeTo(0.8, 1e-12));
    });
  });

  group('the Night bodies follow the calculated stats', () {
    NightTrackValues values({
      Duration bank = Duration.zero,
      int taken = 0,
      bool remoteAvailable = true,
    }) =>
        NightTrackValues.fromStats(NightStatsState(
          bank: bank,
          vacation: vacationStatus(takenDays: taken),
          remote: RemoteStatus(daysAvailable: 1, daysLeft: remoteAvailable ? 1 : 0),
        ));

    test('always give valid positions', () {
      final v = values(
          bank: const Duration(hours: 11), taken: 8, remoteAvailable: false);
      for (final body in NightBody.values) {
        expect(v.progressOf(body), inInclusiveRange(0, 1));
      }
    });

    test('the moon follows the bank', () {
      expect(values().progressOf(NightBody.bonus), 0);
      expect(values(bank: const Duration(hours: 2)).progressOf(NightBody.bonus),
          0.25);
      expect(values(bank: const Duration(hours: 8)).progressOf(NightBody.bonus),
          1);
      // An overdrawn bank (ended early too often) sits at the start.
      expect(
          values(bank: const Duration(hours: -3)).progressOf(NightBody.bonus),
          0);
    });

    test('the vacation comet follows the days taken', () {
      expect(values(taken: 0).progressOf(NightBody.vacation), 0);
      expect(values(taken: 11).progressOf(NightBody.vacation), 0.5);
      expect(values(taken: 22).progressOf(NightBody.vacation), 1);
    });

    test('the remote comet is at the start while the day is free, at the end once used',
        () {
      expect(values().progressOf(NightBody.remote), 0);
      expect(values(remoteAvailable: false).progressOf(NightBody.remote), 1);
    });

    test('changing one stat leaves the other bodies where they were', () {
      final before = values(taken: 5);
      final after = values(taken: 5, remoteAvailable: false);
      expect(after.progressOf(NightBody.remote), 1);
      expect(after.progressOf(NightBody.vacation),
          before.progressOf(NightBody.vacation));
      expect(after.progressOf(NightBody.bonus),
          before.progressOf(NightBody.bonus));
    });
  });
}
