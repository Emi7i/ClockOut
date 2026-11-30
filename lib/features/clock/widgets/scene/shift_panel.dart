import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/utils/shift_time.dart';
import '../../bloc/clock_bloc.dart';
import 'scene_layout.dart';
import 'scene_timeline.dart';

/// What the running-shift screen shows, from the state of the shift.
enum ShiftPanelMode {
  /// No shift is running.
  none,

  /// The shift is running: start time, countdown, the two small buttons.
  running,

  /// The 8 hours are over and nothing rings: the "End shift" sign and the
  /// countdown to the next alarm.
  over,

  /// An alarm is ringing: the "Stop alarm" sign.
  ringing,
}

/// A ringing alarm comes first, then the shift being over, then running.
ShiftPanelMode shiftPanelMode(ClockActive? active) {
  if (active == null) return ShiftPanelMode.none;
  if (active.isRinging) return ShiftPanelMode.ringing;
  if (active.remaining <= Duration.zero) return ShiftPanelMode.over;
  return ShiftPanelMode.running;
}

/// Everything the Figma screens `36:4521` (running), `90:777` (shift over) and
/// `94:2730` (alarm ringing) put around the UFO once it has landed:
///
///  * running  – "Change start time", "Shift started at 8:00 am", the time
///    remaining, "End shift early";
///  * over     – the glass sign "End shift" and "Next alarm in 30 min 15sec";
///  * ringing  – the same sign, saying "Stop alarm" (the countdown fades out);
///    stopping it turns the sign into "End shift".
///
/// It only appears after the UFO has landed, fades out with the Day scene, and
/// fades away when the shift ends. It is dumb on purpose: the buttons only
/// report taps, the home screen decides what they do.
class ShiftPanel extends StatelessWidget {
  final Animation<double> scene;
  final Animation<double> intro;

  /// The running shift, or null when none is.
  final ClockActive? active;
  final bool is12Hour;

  /// How often the alarm repeats once the shift is over (the setting).
  final Duration alarmRepeat;
  final VoidCallback onChangeStart;
  final VoidCallback onEndEarly;
  final VoidCallback onStopAlarm;
  final VoidCallback onEndShift;

  const ShiftPanel({
    super.key,
    required this.scene,
    required this.intro,
    required this.active,
    required this.is12Hour,
    required this.alarmRepeat,
    required this.onChangeStart,
    required this.onEndEarly,
    required this.onStopAlarm,
    required this.onEndShift,
  });

  /// Cross-fade between the running screen, the sign, and nothing.
  static const Duration switchDuration = Duration(milliseconds: 250);

  /// Clear space kept between the top bar and the top of these screens, in
  /// pixels.
  static const double topBarGap = 8;

  @override
  Widget build(BuildContext context) {
    final statusBar = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = SceneLayout(constraints.biggest);
        // The lowest the top bar reaches: the status bar plus the bar itself
        // (which grows with the screen's width, as the scene does). The
        // screens follow the screen's height but never rise above this line.
        final floor =
            statusBar + AppDimensions.topBarHeight * layout.scale + topBarGap;
        return AnimatedBuilder(
          animation: Listenable.merge([scene, intro]),
          child: AnimatedSwitcher(
            duration: switchDuration,
            child: _content(layout, floor),
          ),
          builder: (context, child) {
            final fade = ShiftTimeline.panelFade(intro.value) *
                SceneTimeline.ufoAndCardOpacity(scene.value);
            if (fade <= 0) return const SizedBox.shrink();
            return IgnorePointer(
              ignoring: scene.value > 0.02,
              child: Opacity(opacity: fade, child: child),
            );
          },
        );
      },
    );
  }

  /// A screen's layout: its block sits at the same share of the screen's
  /// height as on the reference phone ([SceneLayout.followingHeight]), so it
  /// looks the same on every phone, and never above the top bar ([floor]).
  static SceneLayout _blockLayout(
    SceneLayout layout,
    double floor,
    double designTop,
  ) =>
      layout
          .followingHeight(designTop: designTop)
          .keepBelow(floor, designTop: designTop);

  Widget _content(SceneLayout layout, double floor) {
    final shift = active;
    final mode = shiftPanelMode(shift);
    return switch (mode) {
      ShiftPanelMode.none => const SizedBox.shrink(key: ValueKey('none')),
      ShiftPanelMode.running => _RunningScreen(
          key: const ValueKey('running'),
          layout: _blockLayout(layout, floor, _RunningScreen.topEdge),
          active: shift!,
          is12Hour: is12Hour,
          onChangeStart: onChangeStart,
          onEndEarly: onEndEarly,
        ),
      ShiftPanelMode.over || ShiftPanelMode.ringing => _SignScreen(
          key: const ValueKey('sign'),
          // The same floor whether or not the button above the sign shows, so
          // the sign never jumps when an alarm starts or stops.
          layout: _blockLayout(layout, floor, _SignScreen.topEdge),
          ringing: mode == ShiftPanelMode.ringing,
          nextAlarm: DurationFormatter.nextAlarm(_untilNextAlarm(shift!)),
          onChangeStart: onChangeStart,
          onStopAlarm: onStopAlarm,
          onEndShift: onEndShift,
        ),
    };
  }

  /// The bloc's own countdown when it has one; otherwise worked out from the
  /// clock (right after an app restart the bloc does not know it yet).
  Duration _untilNextAlarm(ClockActive shift) =>
      shift.nextAlarmIn ??
      nextAlarmAfter(
        clockedInAt: shift.clockedInAt,
        now: shift.currentTime,
        repeatEvery: alarmRepeat,
      ).difference(shift.currentTime);
}

/// A text centred on a point of the Figma frame. The box around it is roomier
/// than Figma's 222 px so that "7 hours 59 min" at 40 px never wraps.
class _Centered extends StatelessWidget {
  final SceneLayout layout;
  final double cx;
  final double cy;
  final double width;

  /// Measure [cy] from the bottom edge instead of the top (see
  /// [SceneLayout.place]).
  final bool bottomAnchored;
  final Widget child;

  const _Centered({
    required this.layout,
    required this.cx,
    required this.cy,
    required this.child,
    this.width = 300,
    this.bottomAnchored = false,
  });

  static const double _room = 200;

  @override
  Widget build(BuildContext context) {
    return layout.place(
      cx - width / 2,
      cy - _room / 2,
      width,
      _room,
      bottomAnchored: bottomAnchored,
      child: Center(child: child),
    );
  }
}

/// `36:4521`: the shift is running.
class _RunningScreen extends StatelessWidget {
  final SceneLayout layout;
  final ClockActive active;
  final bool is12Hour;
  final VoidCallback onChangeStart;
  final VoidCallback onEndEarly;

  const _RunningScreen({
    super.key,
    required this.layout,
    required this.active,
    required this.is12Hour,
    required this.onChangeStart,
    required this.onEndEarly,
  });

  /// How much bigger the running screen is than Figma's frame (1 = Figma's
  /// size): the countdown is what you look at all shift, so everything on it is
  /// large. Tune it here. The End shift / Stop alarm sign is not scaled (but
  /// the "Change start time" button above it is the same as here).
  static const double size = 1.4;

  /// The horizontal middle of the screen.
  static const double _cx = 194;

  // Where everything on this screen sits, in design pixels as they look on
  // the reference phone (middles of each item; see
  // [SceneLayout.followingHeight]). The screen is ONE BLOCK that sits at the
  // same share of the screen's height on every phone, so it looks the same
  // everywhere; its items keep their places relative to each other (they
  // scale with the width). Things are placed with `bottomAnchored: true`,
  // which applies the block's shift.
  static const double _changeStartY = 211.5; // "Change start time" button
  static const double _startedY = 251.4; // "Shift started at 3:17 pm"
  static const double _timerY = 328.4; // the countdown
  static const double _remainingY = 359.2; // "remaining"
  static const double _endEarlyY = 428.5; // "End shift early" button

  /// The highest edge of anything on this screen (the top of "Change start
  /// time"), in design pixels: what must not rise above the top bar.
  static const double topEdge = _changeStartY - 30.968 * size / 2;

  @override
  Widget build(BuildContext context) {
    final s = layout.s;
    final started = DateFormatter.clockTime(active.clockedInAt, is12Hour: is12Hour);
    return Stack(
      children: [
        _changeStartPill(layout, _changeStartY, onChangeStart,
            bottomAnchored: true),
        _Centered(
          layout: layout,
          cx: _cx,
          cy: _startedY,
          bottomAnchored: true,
          child: Text(
            'Shift started at $started',
            textAlign: TextAlign.center,
            style: AppTextStyles.shiftSmall
                .copyWith(fontSize: s(16 * size), color: AppColors.shiftMuted),
          ),
        ),
        // The two lines are placed on their own (Figma's line spacing for this
        // font differs from Flutter's). The longest countdown ("7 hours 59
        // min") is shrunk to fit the screen.
        _Centered(
          layout: layout,
          cx: _cx,
          cy: _timerY,
          bottomAnchored: true,
          width: 360,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              DurationFormatter.remaining(active.remaining),
              textAlign: TextAlign.center,
              style: AppTextStyles.shiftTimer.copyWith(fontSize: s(40 * size)),
            ),
          ),
        ),
        _Centered(
          layout: layout,
          cx: _cx,
          cy: _remainingY,
          bottomAnchored: true,
          child: Text(
            'remaining',
            textAlign: TextAlign.center,
            style: AppTextStyles.shiftSmall.copyWith(fontSize: s(16 * size)),
          ),
        ),
        _Pill(
          layout: layout,
          asset: 'assets/buttons/end_shift_early.png',
          // Figma's button is 108 × 31.
          center: Offset(_cx, _endEarlyY),
          size: Size(108 * size, 30.968 * size),
          label: 'End shift early',
          bottomAnchored: true,
          onTap: onEndEarly,
        ),
      ],
    );
  }
}

/// The "Change start time" button, at the running screen's size, centred on
/// the screen with its middle at design y [centerY]. It is on the running
/// screen and, above the sign, once the shift is over (and nothing rings).
Widget _changeStartPill(
  SceneLayout layout,
  double centerY,
  VoidCallback onTap, {
  bool bottomAnchored = false,
}) {
  return _Pill(
    layout: layout,
    asset: 'assets/buttons/change_start_time.png',
    center: Offset(_RunningScreen._cx, centerY),
    size: Size(173 * _RunningScreen.size, 30.968 * _RunningScreen.size),
    label: 'Change start time',
    bottomAnchored: bottomAnchored,
    onTap: onTap,
  );
}

/// A glass button: its art is an image from `assets/buttons/` (3x, border and
/// rounded corners included) with the label on top. The tap target is the art
/// plus a little room, so it is always at least 48 px tall.
class _Pill extends StatelessWidget {
  final SceneLayout layout;
  final String asset;

  /// Centre and size of the art, in design pixels.
  final Offset center;
  final Size size;
  final String label;

  /// Measure [center]'s y from the bottom edge instead of the top (see
  /// [SceneLayout.place]).
  final bool bottomAnchored;
  final VoidCallback onTap;

  const _Pill({
    required this.layout,
    required this.asset,
    required this.center,
    required this.size,
    required this.label,
    required this.onTap,
    this.bottomAnchored = false,
  });

  /// Extra tap room around the art, in design pixels.
  static const double _pad = 4;

  @override
  Widget build(BuildContext context) {
    final s = layout.s;
    return layout.place(
      center.dx - size.width / 2 - _pad,
      center.dy - size.height / 2 - _pad,
      size.width + 2 * _pad,
      size.height + 2 * _pad,
      bottomAnchored: bottomAnchored,
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(s(_pad)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(asset, fit: BoxFit.fill),
                Center(
                  child: Text(
                    label,
                    maxLines: 1,
                    style: AppTextStyles.pillLabel
                        .copyWith(fontSize: s(12 * _RunningScreen.size)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// `90:777` and `94:2730`: the big glass sign. The same sign serves both: it
/// says "Stop alarm" while an alarm rings and "End shift" once it does not.
class _SignScreen extends StatelessWidget {
  final SceneLayout layout;
  final bool ringing;
  final String nextAlarm;
  final VoidCallback onChangeStart;
  final VoidCallback onStopAlarm;
  final VoidCallback onEndShift;

  const _SignScreen({
    super.key,
    required this.layout,
    required this.ringing,
    required this.nextAlarm,
    required this.onChangeStart,
    required this.onStopAlarm,
    required this.onEndShift,
  });

  // Where everything on this screen sits, in design pixels as they look on
  // the reference phone (see [SceneLayout.followingHeight]). The screen is ONE
  // BLOCK (the button above the sign, the sign and the countdown) that sits at
  // the same share of the screen's height on every phone, so it looks the same
  // everywhere; the button keeps its gap to the sign. Things are placed with
  // `bottomAnchored: true`, which applies the block's shift.

  /// The sign: its top edge and height.
  static const double _signTop = 227.586;
  static const double _signHeight = 182.828;

  /// The middle of the two "Next alarm in" lines under the sign.
  static const double _nextAlarmY = 441;
  static const double _countdownY = 476;

  /// The highest edge of anything on this screen (the top of the "Change start
  /// time" button above the sign), in design pixels: what must not rise above
  /// the top bar.
  static const double topEdge =
      _signTop - _pillGap - 30.968 * _RunningScreen.size;

  /// Space between "Change start time" and the sign below it, in design
  /// pixels. Enough that the button reads as its own button and is never
  /// mistaken for part of (or hidden by) the sign; not so much that it runs
  /// into the top bar.
  static const double _pillGap = 28;

  @override
  Widget build(BuildContext context) {
    final s = layout.s;
    final label = ringing ? 'Stop alarm' : 'End shift';
    // The shift can still be corrected once it is over: the same button as on
    // the running screen, just above the "End shift" sign. Not while an alarm
    // rings: then the only job is to stop it.
    final pillHeight = 30.968 * _RunningScreen.size;
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: ShiftPanel.switchDuration,
            child: ringing
                ? const SizedBox.shrink(key: ValueKey('no-change-start'))
                : Stack(
                    key: const ValueKey('change-start'),
                    children: [
                      _changeStartPill(
                        layout,
                        _signTop - _pillGap - pillHeight / 2,
                        onChangeStart,
                        bottomAnchored: true,
                      ),
                    ],
                  ),
          ),
        ),
        layout.place(
          67,
          _signTop,
          254.583,
          _signHeight,
          bottomAnchored: true,
          child: Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: ringing ? onStopAlarm : onEndShift,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // The same glass art as the Start Shift card.
                  Image.asset('assets/home/sign.png', fit: BoxFit.fill),
                  Center(
                    // Figma's text box: "Stop alarm" wraps inside it.
                    child: SizedBox(
                      width: s(187.823),
                      child: AnimatedSwitcher(
                        duration: ShiftPanel.switchDuration,
                        child: Text(
                          label,
                          key: ValueKey<String>(label),
                          textAlign: TextAlign.center,
                          style: AppTextStyles.shiftSign.copyWith(fontSize: s(48)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // The countdown fades out while the alarm rings and back in once it is
        // stopped. Each line is placed on its own (Figma's line spacing for
        // this font differs from Flutter's).
        Positioned.fill(
          child: AnimatedOpacity(
            opacity: ringing ? 0 : 1,
            duration: ShiftPanel.switchDuration,
            child: Stack(
              children: [
                _Centered(
                  layout: layout,
                  cx: 192,
                  cy: _nextAlarmY,
                  bottomAnchored: true,
                  child: Text(
                    'Next alarm in',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.shiftSmall.copyWith(fontSize: s(16)),
                  ),
                ),
                _Centered(
                  layout: layout,
                  cx: 192,
                  cy: _countdownY,
                  bottomAnchored: true,
                  child: Text(
                    nextAlarm,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.shiftTimer.copyWith(fontSize: s(40)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
