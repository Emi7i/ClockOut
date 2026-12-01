import 'package:material_ui/material_ui.dart';

import 'scene_layout.dart';
import 'scene_swipe.dart';
import 'scene_timeline.dart';
import 'sliding_arrows.dart';

/// The hints that say which way to swipe (Figma [SlidingArrows], one set per
/// scene). The arrows and their word are also a button: [onGo] plays the scene
/// exactly like a swipe. Day shows only while the UFO is PARKED; Night comes
/// with the Night bodies.
class SwipeHints extends StatelessWidget {
  final Animation<double> scene;

  final Animation<double> intro;

  final Listenable lap;

  /// The intro stays at 1 during the lap, so the intro alone cannot tell.
  final bool Function() ufoLapping;

  final ValueChanged<SceneTarget> onGo;

  const SwipeHints({
    super.key,
    required this.scene,
    required this.intro,
    required this.lap,
    required this.ufoLapping,
    required this.onGo,
  });

  /// Tappable only while mostly visible, not while it fades.
  static const double tappableAbove = 0.5;

  static const Duration lapFade = Duration(milliseconds: 250);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = SceneLayout(constraints.biggest);
        return AnimatedBuilder(
          animation: Listenable.merge([scene, intro, lap]),
          builder: (context, _) {
            // Day: with the Day scene, and only while the UFO is parked.
            final dayScene = SceneTimeline.ufoAndCardOpacity(scene.value);
            final parked = ShiftTimeline.dayHintFade(intro.value);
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
