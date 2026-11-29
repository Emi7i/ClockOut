import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import 'night_readout_text.dart';
import 'night_track_values.dart';
import 'scene_timeline.dart';

/// The Night screen's readout, low on the screen: the name and value of the
/// selected body ("Vacation" / "14 of 22 left").
///
/// It fades in with the Night bodies.
class NightReadout extends StatelessWidget {
  final Animation<double> scene;
  final NightTrackValues values;
  final ValueListenable<NightBody> selected;

  const NightReadout({
    super.key,
    required this.scene,
    required this.values,
    required this.selected,
  });

  /// Distance from the bottom edge, where the old "15/30 DAYS" placeholder sat.
  static const double bottomInset = 62;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scene,
      builder: (context, child) {
        final opacity = SceneTimeline.orbitsOpacity(scene.value);
        if (opacity <= 0) return const SizedBox.shrink();
        return IgnorePointer(
          ignoring: opacity < 0.9,
          child: Opacity(opacity: opacity, child: child),
        );
      },
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.only(bottom: bottomInset),
          child: ValueListenableBuilder<NightBody>(
            valueListenable: selected,
            builder: (context, body, _) => AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.bottomCenter,
              child: _Content(body: body, values: values),
            ),
          ),
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  final NightBody body;
  final NightTrackValues values;

  const _Content({required this.body, required this.values});

  @override
  Widget build(BuildContext context) {
    return _GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            nightBodyLabel(body).toUpperCase(),
            style: AppTextStyles.readoutTitle,
          ),
          const SizedBox(height: 2),
          Text(
            nightReadout(body, values),
            textAlign: TextAlign.center,
            style: AppTextStyles.readoutValue,
          ),
        ],
      ),
    );
  }
}

/// The Start Shift card's look in small: glass fill, thin grey border.
class _GlassCard extends StatelessWidget {
  final Widget child;

  const _GlassCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.startCardFill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.startCardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: child,
      ),
    );
  }
}
