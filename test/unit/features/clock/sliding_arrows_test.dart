import 'package:clock_app/features/clock/widgets/scene/sliding_arrows.dart';
import 'package:flutter_test/flutter_test.dart';

/// Figma's keyframes for one set of arrows: when they are (a share of the
/// loop), the opacities rounded to the nearest 5 % (top, middle, bottom arrow)
/// and Figma's own unrounded ones.
class _Case {
  final String name;
  final SlidingArrowsKind kind;
  final List<double> times;
  final List<List<double>> expected;
  final List<List<double>> figma;

  /// Which arrow is the brightest at each of [brightAt]'s times.
  final List<double> brightAt;
  final List<int> brightest;

  const _Case(this.name, this.kind, this.times, this.expected, this.figma,
      this.brightAt, this.brightest);
}

void main() {
  const times = [0.0, 0.001, 0.40993, 0.67249, 1.0];
  const cases = [
    _Case(
      'Day (2 s loop)',
      SlidingArrowsKind.day,
      times,
      [
        [1.00, 1.00, 0.10, 0.30, 1.00],
        [0.50, 0.50, 0.25, 1.00, 0.50],
        [0.15, 0.15, 1.00, 0.65, 0.15],
      ],
      [
        [1.00, 1.00, 0.11, 0.30, 1.00],
        [0.50, 0.50, 0.26, 1.00, 0.50],
        [0.14, 0.14, 1.00, 0.64, 0.14],
      ],
      // top, then bottom, then middle, then back to the top
      [0, 0.40993, 0.67249, 0.999],
      [0, 2, 1, 0],
    ),
    _Case(
      'Night (Day\'s animation turned a half turn: the light travels down)',
      SlidingArrowsKind.night,
      times,
      [
        [0.15, 0.15, 1.00, 0.65, 0.15],
        [0.50, 0.50, 0.25, 1.00, 0.50],
        [1.00, 1.00, 0.10, 0.30, 1.00],
      ],
      [
        [0.14, 0.14, 1.00, 0.64, 0.14],
        [0.50, 0.50, 0.26, 1.00, 0.50],
        [1.00, 1.00, 0.11, 0.30, 1.00],
      ],
      // bottom, then top, then middle, then back to the bottom
      [0, 0.40993, 0.67249, 0.999],
      [2, 0, 1, 2],
    ),
  ];

  test('there are three arrows', () {
    expect(slidingArrowCount, 3);
  });

  test('each set has its own label', () {
    expect(SlidingArrows.labelOf(SlidingArrowsKind.day), 'statistics');
    expect(SlidingArrows.labelOf(SlidingArrowsKind.night), 'shift');
  });

  for (final c in cases) {
    group('arrowOpacity: ${c.name}', () {
      double at(int arrow, double t) => arrowOpacity(c.kind, arrow, t);

      test('hits every keyframe exactly', () {
        for (var a = 0; a < slidingArrowCount; a++) {
          for (var k = 0; k < c.times.length; k++) {
            expect(at(a, c.times[k]), closeTo(c.expected[a][k], 1e-9),
                reason: 'arrow $a at ${c.times[k]}');
          }
        }
      });

      test('the values are Figma\'s rounded to the nearest 5 %', () {
        for (var a = 0; a < slidingArrowCount; a++) {
          for (var k = 0; k < c.times.length; k++) {
            final v = c.expected[a][k];
            expect(v * 20 - (v * 20).round(), closeTo(0, 1e-9),
                reason: 'arrow $a keyframe $k is a multiple of 5 %');
            expect((v - c.figma[a][k]).abs(), lessThanOrEqualTo(0.025 + 1e-9),
                reason: 'arrow $a keyframe $k');
          }
          expect(c.expected[a].first, c.expected[a].last); // the loop closes
        }
      });

      test('the loop is seamless: the end is the start', () {
        for (var a = 0; a < slidingArrowCount; a++) {
          expect(at(a, 1), closeTo(at(a, 0), 1e-9));
        }
      });

      test('the bright arrow is the one expected at the key moments', () {
        for (var i = 0; i < c.brightAt.length; i++) {
          var best = 0;
          for (var a = 1; a < slidingArrowCount; a++) {
            if (at(a, c.brightAt[i]) > at(best, c.brightAt[i])) best = a;
          }
          expect(best, c.brightest[i], reason: 'at ${c.brightAt[i]}');
        }
      });

      test('between two keyframes it eases from one value to the other', () {
        // Figma's curve (0.37, 0, 0.63, 1) is symmetric: halfway in time is
        // halfway in value. (Skip the 0.1 % hold at the start.)
        for (var a = 0; a < slidingArrowCount; a++) {
          for (var k = 1; k < c.times.length - 1; k++) {
            final mid = (c.times[k] + c.times[k + 1]) / 2;
            final from = c.expected[a][k], to = c.expected[a][k + 1];
            final lo = from < to ? from : to, hi = from < to ? to : from;
            final v = at(a, mid);
            expect(v, inInclusiveRange(lo - 1e-9, hi + 1e-9),
                reason: 'arrow $a between keyframes $k and ${k + 1}');
            expect(v, closeTo((from + to) / 2, 1e-3));
          }
        }
      });

      test('always a valid opacity', () {
        for (var a = 0; a < slidingArrowCount; a++) {
          for (var i = 0; i <= 400; i++) {
            expect(at(a, i / 400), inInclusiveRange(0.0, 1.0));
          }
        }
      });
    });
  }

  test('Night is Day turned a half turn: each arrow plays its opposite\'s part',
      () {
    for (var a = 0; a < slidingArrowCount; a++) {
      for (var i = 0; i <= 400; i++) {
        final t = i / 400;
        expect(arrowOpacity(SlidingArrowsKind.night, a, t),
            arrowOpacity(SlidingArrowsKind.day, slidingArrowCount - 1 - a, t),
            reason: 'arrow $a at $t');
      }
    }
  });

  group('which way the bright arrow travels', () {
    /// The order in which the arrows take the lead over one loop, as the
    /// brightest arrow changes (repeats collapsed): e.g. [2, 1, 0] = bottom,
    /// middle, top.
    List<int> leaders(SlidingArrowsKind kind) {
      final order = <int>[];
      for (var i = 0; i <= 1000; i++) {
        var best = 0;
        for (var a = 1; a < slidingArrowCount; a++) {
          if (arrowOpacity(kind, a, i / 1000) >
              arrowOpacity(kind, best, i / 1000)) {
            best = a;
          }
        }
        if (order.isEmpty || order.last != best) order.add(best);
      }
      return order;
    }

    /// Whether every change of leader is one step [step] around the three
    /// arrows (0 top, 1 middle, 2 bottom).
    bool stepsBy(List<int> order, int step) {
      for (var i = 1; i < order.length; i++) {
        if (order[i] != (order[i - 1] + step) % slidingArrowCount) return false;
      }
      return true;
    }

    test('Day: UP, the bottom arrow, then the middle one, then the top', () {
      final order = leaders(SlidingArrowsKind.day);
      expect(stepsBy(order, 2), isTrue, reason: '$order'); // 2 → 1 → 0 → 2…
      expect(order.toSet(), {0, 1, 2});
    });

    test('Night: DOWN, the top arrow first, then the second, then the bottom',
        () {
      final order = leaders(SlidingArrowsKind.night);
      expect(stepsBy(order, 1), isTrue, reason: '$order'); // 0 → 1 → 2 → 0…
      expect(order.toSet(), {0, 1, 2});
    });
  });
}
