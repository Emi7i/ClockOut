import 'package:clock_app/features/clock/bloc/clock_bloc.dart';
import 'package:clock_app/features/clock/widgets/scene/scene_timeline.dart';
import 'package:clock_app/features/clock/widgets/scene/shift_panel.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ClockActive shift({
    Duration remaining = const Duration(hours: 3),
    bool ringing = false,
  }) =>
      ClockActive(
        currentTime: DateTime(2026, 11, 24, 12),
        clockedInAt: DateTime(2026, 11, 24, 7),
        remaining: remaining,
        isRinging: ringing,
      );

  group('shiftPanelMode', () {
    test('no shift: nothing', () {
      expect(shiftPanelMode(null), ShiftPanelMode.none);
    });

    test('time left: the running screen', () {
      expect(shiftPanelMode(shift()), ShiftPanelMode.running);
      expect(shiftPanelMode(shift(remaining: const Duration(seconds: 1))),
          ShiftPanelMode.running);
    });

    test('no time left: the End shift sign', () {
      expect(shiftPanelMode(shift(remaining: Duration.zero)),
          ShiftPanelMode.over);
    });

    test('a ringing alarm comes first', () {
      expect(shiftPanelMode(shift(remaining: Duration.zero, ringing: true)),
          ShiftPanelMode.ringing);
      expect(shiftPanelMode(shift(ringing: true)), ShiftPanelMode.ringing);
    });
  });

  group('the panel fades in only once the UFO has landed', () {
    test('hidden during the flight, in by the end of the intro', () {
      expect(ShiftTimeline.panelFade(0), 0);
      expect(ShiftTimeline.panelFade(0.5), 0);
      expect(ShiftTimeline.panelFade(ShiftTimeline.settledAt), 0);
      expect(ShiftTimeline.panelFade(0.93), inExclusiveRange(0, 1));
      expect(ShiftTimeline.panelFade(1), 1);
    });
  });

  group('the Day swipe hint shows only while the UFO is parked', () {
    test('visible with the UFO above the Start Shift card (intro 0)', () {
      expect(ShiftTimeline.dayHintFade(0), 1);
    });

    test('gone as soon as it takes off, and all the way until it has landed',
        () {
      expect(ShiftTimeline.dayHintFade(ShiftTimeline.restedBelow), 0);
      for (final t in [0.1, 0.3, 0.5, 0.7, ShiftTimeline.settledAt]) {
        expect(ShiftTimeline.dayHintFade(t), 0, reason: 'intro at $t');
      }
    });

    test('back once it has landed (the timer and buttons are there)', () {
      expect(ShiftTimeline.dayHintFade(0.93), inExclusiveRange(0, 1));
      expect(ShiftTimeline.dayHintFade(1), 1);
    });

    test('flying home (the intro in reverse) mirrors it: gone until the '
        'Start Shift card is back, then fades in', () {
      expect(ShiftTimeline.dayHintFade(ShiftTimeline.settledAt), 0);
      expect(ShiftTimeline.dayHintFade(0.4), 0);
      expect(ShiftTimeline.dayHintFade(0.04), inExclusiveRange(0, 1));
      expect(ShiftTimeline.dayHintFade(0), 1);
    });

    test('restFade is 1 at rest and falls to 0 over the first 5 % of the intro',
        () {
      expect(ShiftTimeline.restFade(0), 1);
      expect(ShiftTimeline.restFade(0.025), closeTo(0.5, 1e-9));
      expect(ShiftTimeline.restFade(0.05), 0);
      expect(ShiftTimeline.restFade(1), 0);
    });
  });
}
