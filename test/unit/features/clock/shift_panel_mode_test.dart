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
}
