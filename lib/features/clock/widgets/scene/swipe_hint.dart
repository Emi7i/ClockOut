import 'package:material_ui/material_ui.dart';

import 'scene_layout.dart';
import 'scene_swipe.dart';
import 'scene_timeline.dart';
import 'sliding_arrows.dart';

/// The hints that say which way to swipe: Figma's [SlidingArrows], one set per
/// scene. The arrows and their word are also a button: tapping them does what
/// swiping that way does ([onGo], which plays the scene exactly like a swipe).
/// The pictures themselves take no touches and are hidden from screen readers;
/// a swipe that starts on them still swipes.
///
///  * Day (frame `94:2730`): arrows pointing up and "statistics". They show
///    only while the UFO is PARKED: on the idle screen (above the Start Shift
///    card) and on the running-shift screens (landed on the ring). They hide
///    while it moves: from the tap on Start Shift until it has landed and the
///    timer and buttons are there, and from End shift (the lap, then the UFO
///    flying home) until the Start Shift card is back.
///  * Night (frame `3:3`): arrows pointing down and "shift". They come with the
///    Night bodies, with or without a shift.
class SwipeHints extends StatelessWidget {
  /// 0 = Day, 1 = Night.
  final Animation<double> scene;

  /// The Start Shift intro (0 = the UFO above the card, 1 = landed on the
  /// ring); see [ShiftTimeline].
  final Animation<double> intro;

  /// Ticks while the clock-out lap runs, so the hint can follow it.
  final Listenable lap;

  /// True while the UFO laps around the Earth at clock-out (the intro stays at
  /// 1 during the lap, so the intro alone cannot tell).
  final bool Function() ufoLapping;

  /// Where the scene goes when a hint is tapped: Night from the Day hint, Day
  /// from the Night hint.
  final ValueChanged<SceneTarget> onGo;

  const SwipeHints({
    super.key,
    required this.scene,
    required this.intro,
    required this.lap,
    required this.ufoLapping,
    required this.onGo,
  });

  /// A hint can be tapped only while it is mostly there (not while it fades in
  /// or out as the UFO or the scene moves).
  static const double tappableAbove = 0.5;

  /// How long the Day hint takes to fade out when the lap starts and back in
  /// when it is over.
  static const Duration lapFade = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = SceneLayout(constraints.biggest);
        return AnimatedBuilder(
          animation: Listenable.merge([scene, intro, lap]),
          builder: (context, _) {
            // Day: with the Day scene (it fades out first when the scene
            // moves to Night, like the UFO and the Start Shift card), and
            // only while the UFO is parked.
            final dayScene = SceneTimeline.ufoAndCardOpacity(scene.value);
            final parked = ShiftTimeline.dayHintFade(intro.value);
            // Night: with the Night bodies.
            final night = SceneTimeline.orbitsOpacity(scene.value);
            return Stack(
              fit: StackFit.expand,
              children: [
                // The lap (intro stays at 1) fades the hint out and back.
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: ufoLapping() ? 0 : 1),
                  duration: lapFade,
                  builder: (context, notLapping, _) {
                    final day = dayScene * parked * notLapping;
                    if (day <= 0) return const SizedBox.shrink();
                    return Opacity(
                      opacity: day,
                      child: SlidingArrows(
                        layout: layout,
                        kind: SlidingArrowsKind.day,
                        onTap: day < tappableAbove
                            ? null
                            : () => onGo(SceneTarget.night),
                      ),
                    );
                  },
                ),
                if (night > 0)
                  Opacity(
                    opacity: night,
                    child: SlidingArrows(
                      layout: layout,
                      kind: SlidingArrowsKind.night,
                      onTap: night < tappableAbove
                          ? null
                          : () => onGo(SceneTarget.day),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
