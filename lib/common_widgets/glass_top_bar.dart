import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';
import 'glass_button.dart';
import 'glass_surface.dart';

class GlassTopBar extends StatelessWidget {
  final String timeLabel;
  final bool alarmOn;
  final VoidCallback onSettingsTap;
  final VoidCallback onAlarmTap;
  final VoidCallback onCalendarTap;

  const GlassTopBar({
    super.key,
    required this.timeLabel,
    required this.alarmOn,
    required this.onSettingsTap,
    required this.onAlarmTap,
    required this.onCalendarTap,
  });

  static const double designWidth = 388;

  static const Offset _settings = Offset(23, 14);
  static const Offset _clock = Offset(88, 14);
  static const Size _clockSize = Size(145.5, 54.57);
  static const Offset _alarm = Offset(242, 15);
  static const Offset _calendar = Offset(308, 15);

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;

    return LayoutBuilder(
      builder: (context, constraints) {
        final s = constraints.maxWidth / designWidth;

        Widget at(Offset p, Widget child) =>
            Positioned(left: p.dx * s, top: p.dy * s, child: child);

        return SizedBox(
          height: AppDimensions.topBarHeight * s,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              at(
                _settings,
                GlassButton(
                  icon: GlassIcon.settings,
                  semanticLabel: 'Settings',
                  onTap: onSettingsTap,
                  scale: s,
                ),
              ),
              at(
                _clock,
                RepaintBoundary(
                  child: GlassSurface(
                    look: GlassLook.clock(accent),
                    designSize: _clockSize,
                    scale: s,
                    child: Center(
                      child: Semantics(
                        label: 'Time $timeLabel',
                        child: ExcludeSemantics(
                          child: Text(
                            timeLabel,
                            maxLines: 1,
                            style: AppTextStyles.glassClock.copyWith(
                              fontSize: 24 * s,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              at(
                _alarm,
                GlassButton(
                  icon: GlassIcon.alarm,
                  semanticLabel: 'Alarm',
                  toggled: alarmOn,
                  lit: alarmOn,
                  onTap: onAlarmTap,
                  scale: s,
                ),
              ),
              at(
                _calendar,
                GlassButton(
                  icon: GlassIcon.calendar,
                  semanticLabel: 'Calendar',
                  onTap: onCalendarTap,
                  scale: s,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
