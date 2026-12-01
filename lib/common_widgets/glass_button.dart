import 'dart:ui' as ui;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';
import 'glass_surface.dart';

/// [back] is the Settings screen's back arrow, in the same stroke as the gear.
enum GlassIcon { settings, calendar, alarm, back }

class _Part {
  final String asset;
  final double left;
  final double top;
  final double width;
  final double height;

  const _Part(this.asset, this.left, this.top, this.width, this.height);
}

const _parts = <GlassIcon, List<_Part>>{
  GlassIcon.settings: [
    _Part('assets/icons/glass_settings.svg', 2.13, 1.7, 19.7419, 20.6),
  ],
  GlassIcon.calendar: [
    _Part('assets/icons/glass_calendar.svg', 2.7, 2.2, 18.6, 19.6),
  ],
  GlassIcon.alarm: [
    _Part('assets/icons/glass_alarm_speaker.svg', 1.7, 4.2, 9.6, 15.6),
    _Part('assets/icons/glass_alarm_waves.svg', 13.7, 4.2, 8.1, 15.6),
  ],
  GlassIcon.back: [
    _Part('assets/icons/glass_back.svg', 7.6, 3.7, 9, 16.6),
  ],
};

/// Smoked glass (Figma "Liquid glass"). Lit takes the user's accent; unlit is
/// graphite (alarm off).
class GlassButton extends StatefulWidget {
  final GlassIcon icon;
  final bool lit;
  final VoidCallback onTap;
  final String semanticLabel;

  final bool? toggled;
  final double scale;

  const GlassButton({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.lit = true,
    this.toggled,
    this.scale = 1,
  });

  static const Size designSize = Size(57, 54);

  static const Duration switchDuration = Duration(milliseconds: 200);

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final s = widget.scale;
    final lit = widget.lit;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      toggled: widget.toggled,
      onTap: widget.onTap,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: (_) => _press(true),
          onTapUp: (_) => _press(false),
          onTapCancel: () => _press(false),
          child: RepaintBoundary(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 80),
              opacity: _pressed ? 0.7 : 1,
              child: SizedBox.fromSize(
                size: GlassButton.designSize * s,
                child: AnimatedSwitcher(
                  duration: GlassButton.switchDuration,
                  // The shadows and the glow reach past the button's box.
                  layoutBuilder: (current, previous) => Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [...previous, if (current != null) current],
                  ),
                  child: GlassSurface(
                    key: ValueKey<bool>(lit),
                    look: lit ? GlassLook.lit(accent) : GlassLook.unlit(),
                    designSize: GlassButton.designSize,
                    scale: s,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 16.5 * s,
                          top: 14 * s,
                          child: GlassGlyph(
                            icon: widget.icon,
                            color: lit ? accent : AppColors.glassIconOff,
                            glow: lit,
                            scale: s,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GlassGlyph extends StatelessWidget {
  final GlassIcon icon;
  final Color color;
  final bool glow;
  final double scale;

  const GlassGlyph({
    super.key,
    required this.icon,
    required this.color,
    this.glow = false,
    this.scale = 1,
  });

  static const double frame = 24;

  static const double wideBlur = 9;
  static const double wideAlpha = 0.2;
  static const double tightBlur = 5;
  static const double tightAlpha = 0.44;

  Widget _drawn(Color c) => Stack(
        clipBehavior: Clip.none,
        children: [
          for (final p in _parts[icon]!)
            Positioned(
              left: p.left * scale,
              top: p.top * scale,
              width: p.width * scale,
              height: p.height * scale,
              child: SvgPicture.asset(
                p.asset,
                width: p.width * scale,
                height: p.height * scale,
                colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
              ),
            ),
        ],
      );

  Widget _glowing(double blur, double alpha) {
    // Blur sigma is half the CSS blur radius.
    final sigma = blur / 2 * scale;
    return ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.decal,
      ),
      child: _drawn(color.withValues(alpha: color.a * alpha)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: frame * scale,
      height: frame * scale,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (glow) ...[
            Positioned.fill(child: _glowing(wideBlur, wideAlpha)),
            Positioned.fill(child: _glowing(tightBlur, tightAlpha)),
          ],
          Positioned.fill(child: _drawn(color)),
        ],
      ),
    );
  }
}
