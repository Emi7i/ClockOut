import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import 'night_readout_text.dart';
import 'night_track_values.dart';
import 'scene_layout.dart';
import 'scene_timeline.dart';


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

  /// Cross-fade between two bodies' texts.
  static const Duration switchDuration = Duration(milliseconds: 180);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: scene,
      builder: (context, child) {
        final opacity = SceneTimeline.orbitsOpacity(scene.value);
        if (opacity <= 0) return const SizedBox.shrink();
        return IgnorePointer(child: Opacity(opacity: opacity, child: child));
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = SceneLayout(constraints.biggest);
          return ValueListenableBuilder<NightBody>(
            valueListenable: selected,
            builder: (context, body, _) => AnimatedSwitcher(
              duration: switchDuration,
              child: _StatBlock(
                key: ValueKey<NightBody>(body),
                layout: layout,
                body: body,
                values: values,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Where a body's text sits in the Figma frame: its centre and width, in
/// design pixels.
class _Spot {
  final double centerX;
  final double centerY;
  final double width;
  final Color color;

  const _Spot(this.centerX, this.centerY, this.width, this.color);
}

const _spots = {
  NightBody.vacation: _Spot(199.5, 679, 249, AppColors.vacationPink),
  NightBody.remote: _Spot(199.5, 673, 249, AppColors.remotePurple),
  // Figma's text box is 222 wide for 24 px; at 32 px "2 hours 3 minutes" needs
  // more, so the box is wider (same centre) and the figure stays on one line.
  NightBody.bonus: _Spot(200, 668.5, 340, AppColors.bonusGreen),
};

/// One body's text, centred on its spot.
class _StatBlock extends StatelessWidget {
  final SceneLayout layout;
  final NightBody body;
  final NightTrackValues values;

  const _StatBlock({
    super.key,
    required this.layout,
    required this.body,
    required this.values,
  });

  /// Room around the spot's centre; the text is centred inside it and may
  /// need more height than Figma's own text box (the Bonus one is 53 px).
  static const double _room = 200;

  @override
  Widget build(BuildContext context) {
    final spot = _spots[body]!;
    final stat = nightStat(body, values);
    final s = layout.s;

    final title = AppTextStyles.statTitle.copyWith(fontSize: s(32));
    // The figure is the same size as its title ("Bonus earned:" and "2 hours 3
    // minutes" are both 32).
    final value = title.copyWith(color: spot.color);

    return Stack(
      children: [
        layout.place(
          spot.centerX - spot.width / 2,
          spot.centerY - _room / 2,
          spot.width,
          _room,
          bottomAnchored: true,
          child: Center(
            child: MergeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(stat.title, textAlign: TextAlign.center, style: title),
                  Text(stat.value, textAlign: TextAlign.center, style: value),
                  if (stat.note != null)
                    Text(stat.note!, textAlign: TextAlign.center, style: title),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
