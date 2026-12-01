import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/duration_formatter.dart';
import '../../../../core/utils/shift_time.dart';
import '../../bloc/clock_bloc.dart';
import 'scene_layout.dart';
import 'scene_timeline.dart';

enum ShiftPanelMode {
  none,

  running,

  over,

  ringing,
}

/// Ringing wins, then over, then running.
ShiftPanelMode shiftPanelMode(ClockActive? active) {
  if (active == null) return ShiftPanelMode.none;
  if (active.isRinging) return ShiftPanelMode.ringing;
  if (active.remaining <= Duration.zero) return ShiftPanelMode.over;
  return ShiftPanelMode.running;
}

/// Running-shift UI around the landed UFO (Figma 36:4521, 90:777, 94:2730).
/// Dumb: it reports taps, HomeScreen decides what they do.
class ShiftPanel extends StatelessWidget {
  final Animation<double> scene;
  final Animation<double> intro;

  final ClockActive? active;
  final bool is12Hour;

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

  static const Duration switchDuration = Duration(milliseconds: 250);

  static const double topBarGap = 8;

  @override
  Widget build(BuildContext context) {
    final statusBar = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = SceneLayout(constraints.biggest);
        // The panel never rises above the top bar.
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

  /// Sits at the same share of the screen's height as on the reference phone,
  /// never above the top bar.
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
          // Same floor with or without the button above the sign, so the sign
          // never jumps.
          layout: _blockLayout(layout, floor, _SignScreen.topEdge),
          ringing: mode == ShiftPanelMode.ringing,
          nextAlarm: DurationFormatter.nextAlarm(_untilNextAlarm(shift!)),
          onChangeStart: onChangeStart,
          onStopAlarm: onStopAlarm,
          onEndShift: onEndShift,
        ),
    };
  }

  /// The bloc's countdown, or worked out from the clock right after a restart.
  Duration _untilNextAlarm(ClockActive shift) =>
      shift.nextAlarmIn ??
      nextAlarmAfter(
        clockedInAt: shift.clockedInAt,
        now: shift.currentTime,
        repeatEvery: alarmRepeat,
      ).difference(shift.currentTime);
}

/// Text centred on a point of the Figma frame; the box is roomy so "7 hours 59
/// min" never wraps.
class _Centered extends StatelessWidget {
  final SceneLayout layout;
  final double cx;
  final double cy;
  final double width;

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

/// Figma 36:4521: the shift is running.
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

  /// Bigger than Figma: the countdown is what you look at all shift.
  static const double size = 1.4;

  static const double _cx = 194;

  // Design-pixel positions on the reference phone, as one block (see
  // docs/home-scene.md).
  static const double _changeStartY = 211.5; // "Change start time" button
  static const double _startedY = 251.4; // "Shift started at 3:17 pm"
  static const double _timerY = 328.4; // the countdown
  static const double _remainingY = 359.2; // "remaining"
  static const double _endEarlyY = 428.5; // "End shift early" button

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
        // Lines are placed on their own: Figma's line spacing for Iceland
        // differs from Flutter's.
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

/// On the running screen, and above the sign once the shift is over.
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

/// Art from assets/buttons with the label on top; the tap target is at least 48
/// px tall.
class _Pill extends StatelessWidget {
  final SceneLayout layout;
  final String asset;

  final Offset center;
  final Size size;
  final String label;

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

/// Figma 90:777, 94:2730: one sign, "Stop alarm" while ringing, "End shift"
/// otherwise.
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

  // Design-pixel positions on the reference phone (see docs/home-scene.md).

  static const double _signTop = 227.586;
  static const double _signHeight = 182.828;

  static const double _nextAlarmY = 441;
  static const double _countdownY = 476;

  static const double topEdge =
      _signTop - _pillGap - 30.968 * _RunningScreen.size;

  static const double _pillGap = 28;

  @override
  Widget build(BuildContext context) {
    final s = layout.s;
    final label = ringing ? 'Stop alarm' : 'End shift';
    // Not while an alarm rings: then the only job is to stop it.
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
                  Image.asset('assets/home/sign.png', fit: BoxFit.fill),
                  Center(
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
        // Fades out while the alarm rings and back in once stopped.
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
