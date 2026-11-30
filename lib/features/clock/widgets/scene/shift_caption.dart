import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import 'curved_text.dart';
import 'scene_layout.dart';
import 'ufo_pose.dart';

/// The caption curved above the dashed ring ("Feeding cats ..."), centred on
/// the top of the ring, with its three dots coming and going in a loop.
///
/// [text] is the caption WITHOUT dots; when it changes (a new hour of the
/// shift) the old one fades out as the new one fades in. An empty [text]
/// shows nothing. The caption does not turn with the ring.
class ShiftCaption extends StatefulWidget {
  final ValueListenable<String> text;
  final SceneLayout layout;

  const ShiftCaption({super.key, required this.text, required this.layout});

  /// Gap between the ring's dashes and the text's baseline, in design pixels.
  /// Measured on the Figma frame: the letters end about 14 px above the
  /// dashed line.
  static const double gap = 14;

  /// Text size in design pixels. Figma draws it at 16; it is 2 bigger here to
  /// read better.
  static const double fontSize = 18;

  @override
  State<ShiftCaption> createState() => _ShiftCaptionState();
}

class _ShiftCaptionState extends State<ShiftCaption>
    with SingleTickerProviderStateMixin {
  /// 0..1, looping: how far along the dots' none → . → .. → ... cycle.
  late final AnimationController _dots = AnimationController(
    vsync: this,
    duration: AppConstants.captionDotsLoop,
  )..repeat();

  @override
  void dispose() {
    _dots.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: widget.text,
      builder: (context, text, _) => AnimatedSwitcher(
        duration: AppConstants.captionChangeFade,
        child: text.isEmpty
            ? const SizedBox.expand(key: ValueKey<String>(''))
            : Semantics(
                key: ValueKey<String>(text),
                label: text,
                excludeSemantics: true,
                child: _CaptionArc(
                  text: text,
                  layout: widget.layout,
                  dots: _dots,
                ),
              ),
      ),
    );
  }
}

/// One caption on its arc. The glyphs are measured once per screen size.
class _CaptionArc extends StatefulWidget {
  final String text;
  final SceneLayout layout;
  final Animation<double> dots;

  const _CaptionArc({
    required this.text,
    required this.layout,
    required this.dots,
  });

  @override
  State<_CaptionArc> createState() => _CaptionArcState();
}

class _CaptionArcState extends State<_CaptionArc> {
  CurvedTextLayout? _glyphs;
  (double, double)? _builtFor;

  CurvedTextLayout _layout() {
    final l = widget.layout;
    final key = (l.scale, l.bottomShift);
    if (_glyphs == null || _builtFor != key) {
      _glyphs?.dispose();
      _builtFor = key;
      _glyphs = CurvedTextLayout.build(
        base: widget.text,
        style: AppTextStyles.shiftCaption
            .copyWith(fontSize: l.s(ShiftCaption.fontSize)),
        // The ring's ellipse, a little bigger so the text rides above it.
        center: Offset(
          UfoGeometry.ringCenter.dx * l.scale,
          UfoGeometry.ringCenter.dy * l.scale + l.bottomShift,
        ),
        radiusX: l.s(UfoGeometry.ringRadiusX + ShiftCaption.gap),
        radiusY: l.s(UfoGeometry.ringRadiusY + ShiftCaption.gap),
      );
    }
    return _glyphs!;
  }

  @override
  void dispose() {
    _glyphs?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.infinite,
      painter: CurvedTextPainter(layout: _layout(), phase: widget.dots),
    );
  }
}
