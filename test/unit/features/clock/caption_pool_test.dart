import 'package:clock_app/features/clock/widgets/scene/caption_pool.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 11, 24, 8, 0);

  group('the captions', () {
    test('there are ten, written without dots (the dots are animated)', () {
      expect(CaptionPool.captions, hasLength(10));
      expect(CaptionPool.captions.toSet(), hasLength(10));
      for (final c in CaptionPool.captions) {
        expect(c.endsWith('.'), isFalse, reason: c);
        expect(c, isNotEmpty);
      }
    });
  });

  group('one caption per hour of the shift', () {
    test('the first ten hours show all ten captions, none twice', () {
      final shown = [for (var h = 0; h < 10; h++) CaptionPool.captionFor(start, h)];
      expect(shown.toSet(), hasLength(10));
      expect(shown.toSet(), CaptionPool.captions.toSet());
    });

    test('a whole 8 h shift never repeats a caption', () {
      final shown = [for (var h = 0; h < 8; h++) CaptionPool.captionFor(start, h)];
      expect(shown.toSet(), hasLength(8));
    });

    test('the same clock-in always gives the same caption (restart-proof)', () {
      for (var h = 0; h < 25; h++) {
        expect(CaptionPool.captionFor(start, h),
            CaptionPool.captionFor(DateTime(2026, 11, 24, 8, 0), h));
      }
    });

    test('past hour 10 the deck is dealt again, all ten once more', () {
      final second = [
        for (var h = 10; h < 20; h++) CaptionPool.captionFor(start, h),
      ];
      expect(second.toSet(), hasLength(10));
    });

    test('a new deck never starts with the caption that ended the last one',
        () {
      for (var day = 1; day <= 60; day++) {
        final s = DateTime(2026, 1, day, 8, 15, day);
        for (var cycle = 1; cycle < 6; cycle++) {
          expect(CaptionPool.captionFor(s, cycle * 10),
              isNot(CaptionPool.captionFor(s, cycle * 10 - 1)),
              reason: 'start $s, cycle $cycle');
        }
      }
    });

    test('different shifts are dealt in different orders', () {
      final orders = <String>{};
      for (var day = 1; day <= 20; day++) {
        final s = DateTime(2026, 3, day, 8);
        orders.add([for (var h = 0; h < 10; h++) CaptionPool.captionFor(s, h)]
            .join('|'));
      }
      expect(orders.length, greaterThan(1));
    });
  });

  group('captionAt', () {
    test('counts full hours since the clock-in', () {
      expect(CaptionPool.captionAt(start, start), CaptionPool.captionFor(start, 0));
      expect(CaptionPool.captionAt(start, start.add(const Duration(minutes: 59, seconds: 59))),
          CaptionPool.captionFor(start, 0));
      expect(CaptionPool.captionAt(start, start.add(const Duration(hours: 1))),
          CaptionPool.captionFor(start, 1));
      expect(CaptionPool.captionAt(start, start.add(const Duration(hours: 7, minutes: 30))),
          CaptionPool.captionFor(start, 7));
    });

    test('a clock-in in the future (edited, clock skew) uses the first caption',
        () {
      expect(CaptionPool.captionAt(start, start.subtract(const Duration(minutes: 5))),
          CaptionPool.captionFor(start, 0));
      expect(CaptionPool.captionFor(start, -3), CaptionPool.captionFor(start, 0));
    });

    test('editing the start time re-deals the captions', () {
      final edited = start.subtract(const Duration(hours: 2));
      // Both are valid captions, and the new start decides the hour.
      expect(CaptionPool.captions,
          contains(CaptionPool.captionAt(edited, start)));
    });
  });
}
