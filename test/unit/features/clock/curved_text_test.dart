import 'dart:math' as math;

import 'package:clock_app/features/clock/widgets/scene/curved_text.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const center = Offset(200, 800);
  const rx = 230.0, ry = 210.0;

  GlyphPlacement at(double d) =>
      CurvedTextMath.placeAt(d, center: center, radiusX: rx, radiusY: ry);

  group('CurvedTextMath', () {
    test('distance 0 is the very top of the ellipse, upright', () {
      final p = at(0);
      expect(p.position.dx, closeTo(200, 1e-9));
      expect(p.position.dy, closeTo(800 - ry, 1e-9));
      expect(p.rotation, closeTo(0, 1e-12));
    });

    test('left and right of the top mirror each other', () {
      for (final d in [3.0, 10.0, 25.0, 47.5, 80.0]) {
        final l = at(-d), r = at(d);
        expect(l.position.dx - center.dx, closeTo(-(r.position.dx - center.dx), 1e-9));
        expect(l.position.dy, closeTo(r.position.dy, 1e-9));
        expect(l.rotation, closeTo(-r.rotation, 1e-12));
      }
    });

    test('moving away from the top goes down and tilts the glyph more', () {
      var lastY = at(0).position.dy;
      var lastTilt = 0.0;
      for (final d in [5.0, 15.0, 30.0, 60.0, 100.0]) {
        final p = at(d);
        expect(p.position.dy, greaterThan(lastY));
        expect(p.rotation, greaterThan(lastTilt)); // right side turns clockwise
        lastY = p.position.dy;
        lastTilt = p.rotation;
      }
    });

    test('distances are measured along the curve', () {
      // Over a short stretch the curve is nearly straight, so the chord
      // between two placements is (almost exactly) the distance asked for.
      final a = at(20), b = at(30);
      expect((b.position - a.position).distance, closeTo(10, 0.02));
      // And a full quarter of the ellipse is about its perimeter / 4.
      final quarter = math.pi / 4 * (3 * (rx + ry) - math.sqrt((3 * rx + ry) * (rx + 3 * ry)));
      final end = CurvedTextMath.phiForArc(quarter, rx, ry);
      expect(end, closeTo(math.pi / 2, 0.01));
    });

    test('the dots come in one by one: 0, 1, 2, 3', () {
      expect(CurvedTextMath.visibleDots(0), 0);
      expect(CurvedTextMath.visibleDots(0.24), 0);
      expect(CurvedTextMath.visibleDots(0.25), 1);
      expect(CurvedTextMath.visibleDots(0.5), 2);
      expect(CurvedTextMath.visibleDots(0.75), 3);
      expect(CurvedTextMath.visibleDots(0.999), 3);
      expect(CurvedTextMath.visibleDots(1), 3); // never beyond the last dot
    });
  });

  group('CurvedTextLayout', () {
    const style = TextStyle(fontSize: 16, fontFamily: 'Roboto');

    testWidgets('one glyph per letter and dot (spaces are skipped), dots last',
        (t) async {
      final layout = CurvedTextLayout.build(
        base: 'Hi you',
        style: style,
        center: center,
        radiusX: rx,
        radiusY: ry,
      );
      addTearDown(layout.dispose);

      // H i y o u  +  . . .
      expect(layout.glyphs, hasLength(8));
      expect(layout.glyphs.map((g) => g.dot), [-1, -1, -1, -1, -1, 0, 1, 2]);
    });

    testWidgets('the text is centred on the top and runs left to right',
        (t) async {
      final layout = CurvedTextLayout.build(
        base: 'Feeding cats',
        style: style,
        center: center,
        radiusX: rx,
        radiusY: ry,
      );
      addTearDown(layout.dispose);

      final xs = layout.glyphs.map((g) => g.placement.position.dx).toList();
      expect(xs, orderedEquals([...xs]..sort()));
      // Centred: the middle of the first and last glyph is on the axis.
      expect((xs.first + xs.last) / 2, closeTo(center.dx, 1.5));
      // Everything sits on the top arc, above the ellipse's centre line.
      for (final g in layout.glyphs) {
        expect(g.placement.position.dy, lessThan(center.dy));
      }
      // The ends lean outwards, away from each other.
      expect(layout.glyphs.first.placement.rotation, lessThan(0));
      expect(layout.glyphs.last.placement.rotation, greaterThan(0));
    });
  });
}
