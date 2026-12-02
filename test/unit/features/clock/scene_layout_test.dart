import 'package:clock_app/features/clock/widgets/scene/scene_layout.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SceneLayout', () {
    test('the design frame itself: scale 1, nothing shifted', () {
      final l = SceneLayout(const Size(388, 764));
      expect(l.scale, 1);
      expect(l.bottomShift, 0);
    });

    test('a taller phone gets extra room above the bottom-anchored things',
        () {
      final l = SceneLayout(const Size(388, 900));
      expect(l.bottomShift, 136);
      expect(l.rect(0, 100, 10, 10, bottomAnchored: true).top, 236);
      expect(l.rect(0, 100, 10, 10).top, 100); // top-anchored: unchanged
    });

    test('a shorter phone moves them up with the bottom', () {
      final l = SceneLayout(const Size(388, 700));
      expect(l.bottomShift, -64);
      expect(l.rect(0, 100, 10, 10, bottomAnchored: true).top, 36);
    });
  });

  group('followingHeight: a block at the same share of the screen height', () {
    // The top of the block, at design y 190, as a share of the screen height.
    double share(Size size, {double designTop = 190}) {
      final l = SceneLayout(size).followingHeight(designTop: designTop);
      return l.rect(0, designTop, 10, 10, bottomAnchored: true).top / size.height;
    }

    test('the reference phone is a Galaxy A55: 384 × 832 dp', () {
      expect(SceneLayout.referencePhoneWidth, 384);
      expect(SceneLayout.referencePhoneHeight, 832);
      // 76.7 design pixels taller than Figma's 764.
      expect(SceneLayout.referenceDesignHeight, closeTo(840.667, 0.001));
    });

    test('on the reference phone itself nothing is shifted at all', () {
      final l = SceneLayout(const Size(384, 832)).followingHeight(designTop: 190);
      expect(l.bottomShift, closeTo(0, 1e-9));
      // So a coordinate lands exactly where it was tuned (× the scale).
      expect(l.rect(0, 227.586, 10, 10, bottomAnchored: true).top,
          closeTo(227.586 * 384 / 388, 1e-9));
    });

    test('on every phone the block\'s top is the SAME SHARE of the height', () {
      final onReference = share(const Size(384, 832));
      expect(onReference, closeTo(190 / SceneLayout.referenceDesignHeight, 1e-9));
      for (final size in const [
        Size(360, 640), // an old 16:9 phone
        Size(360, 780),
        Size(384, 832), // the reference
        Size(393, 852),
        Size(412, 915), // a tall one
        Size(430, 932),
        Size(388, 764), // Figma's frame
      ]) {
        expect(share(size), closeTo(onReference, 1e-9), reason: '$size');
      }
    });

    test('a taller phone puts it lower, a shorter one higher', () {
      double top(double h) => SceneLayout(Size(384, h))
          .followingHeight(designTop: 190)
          .rect(0, 190, 10, 10, bottomAnchored: true)
          .top;
      expect(top(900), greaterThan(top(832)));
      expect(top(832), greaterThan(top(700)));
    });

    test('the block keeps its shape: its gaps are only scaled by the width',
        () {
      for (final size in const [Size(360, 640), Size(412, 915), Size(384, 832)]) {
        final l = SceneLayout(size).followingHeight(designTop: 190);
        final a = l.rect(0, 190, 10, 10, bottomAnchored: true).top;
        final b = l.rect(0, 430, 10, 10, bottomAnchored: true).top;
        expect(b - a, closeTo(240 * l.scale, 1e-9), reason: '$size');
      }
    });

    test('keeps the scale and the size, and works with keepBelow', () {
      final base = SceneLayout(const Size(384, 560));
      final r = base.followingHeight(designTop: 190);
      expect(r.scale, base.scale);
      expect(r.size, base.size);
      // A short phone: its natural top is above a floor of 200, so it stops there.
      final k = r.keepBelow(200, designTop: 190);
      expect(k.rect(0, 190, 10, 10, bottomAnchored: true).top, closeTo(200, 1e-9));
    });
  });

  group('keepBelow: never rise above a floor', () {
    test('a phone with room is not changed at all', () {
      final l = SceneLayout(const Size(388, 900));
      final k = l.keepBelow(126, designTop: 190);
      expect(k.bottomShift, l.bottomShift);
      expect(k.scale, l.scale);
      expect(k.size, l.size);
      expect(k.rect(0, 190, 10, 10, bottomAnchored: true).top, 326);
    });

    test('the design frame has room too (the thing starts at y 190 > 126)',
        () {
      final k = SceneLayout(const Size(388, 764)).keepBelow(126, designTop: 190);
      expect(k.bottomShift, 0);
    });

    test('a short phone: the top of the thing stops exactly at the floor', () {
      final l = SceneLayout(const Size(388, 560)); // shift −204
      expect(l.rect(0, 190, 10, 10, bottomAnchored: true).top, lessThan(0));

      final k = l.keepBelow(126, designTop: 190);
      expect(k.rect(0, 190, 10, 10, bottomAnchored: true).top, 126);
      // Everything else on the screen moves by the same amount: its distances
      // from each other do not change.
      final gap = k.rect(0, 430, 10, 10, bottomAnchored: true).top -
          k.rect(0, 190, 10, 10, bottomAnchored: true).top;
      expect(gap, 240);
    });

    test('works at another width (the floor is in screen pixels)', () {
      final l = SceneLayout(const Size(360, 640)); // scale 0.9278
      final k = l.keepBelow(94, designTop: 156);
      expect(k.scale, closeTo(0.9278, 0.0001));
      expect(k.rect(0, 156, 10, 10, bottomAnchored: true).top,
          greaterThanOrEqualTo(94 - 1e-9));
    });

    test('top-anchored things are not touched', () {
      final k = SceneLayout(const Size(388, 560)).keepBelow(126, designTop: 190);
      expect(k.rect(0, 295, 10, 10).top, 295);
    });
  });
}
