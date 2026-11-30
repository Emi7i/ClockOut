import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';

/// ─────────────────────────────────────────────────────────────
///  GLASS SURFACE
///  The smoked glass of the home scene's top bar (Figma "Liquid glass"):
///  a dark gradient with a bright rim, shadows outside and inside, an inner
///  bevel, a shine along the top and, when it is lit, a light along the bottom.
///
///  Whatever glows takes the user's accent colour (the "lit" look), so the
///  buttons follow the colour picked in Settings.
///
///  Everything is in Figma design pixels and drawn at [GlassSurface.scale].
/// ─────────────────────────────────────────────────────────────

/// A shadow in design pixels (CSS "blur radius", not a sigma).
class GlassShadow {
  final double dx;
  final double dy;
  final double blur;
  final Color color;

  const GlassShadow(this.dx, this.dy, this.blur, this.color);

  @override
  bool operator ==(Object other) =>
      other is GlassShadow &&
      other.dx == dx &&
      other.dy == dy &&
      other.blur == blur &&
      other.color == color;

  @override
  int get hashCode => Object.hash(dx, dy, blur, color);
}

/// How one piece of glass looks.
class GlassLook {
  /// The vertical gradient of the glass and where its colours sit.
  final List<Color> fill;
  final List<double> stops;

  /// The bright line around it.
  final Color rim;

  /// Shadows around the glass (never seen through it) and inside its edge.
  final List<GlassShadow> shadows;
  final List<GlassShadow> insetShadows;

  /// The thin bevel inside the rim, the shine along the top (its brightest
  /// colour, fading out to both sides) and the light along the bottom edge.
  /// Any of them may be left out.
  final Color? bevel;
  final Color? shine;
  final Color? edgeLight;

  const GlassLook({
    required this.fill,
    required this.stops,
    required this.rim,
    required this.shadows,
    required this.insetShadows,
    this.bevel,
    this.shine,
    this.edgeLight,
  });

  /// The pale rim of the glass: the accent, washed out almost to white
  /// (Figma's `#DEF9FF` is its cyan washed out by 84 %).
  static Color rimOf(Color accent) =>
      Color.lerp(Colors.white, accent, 0.16)!.withValues(alpha: 0.9);

  /// The bottom of the glass, which takes a little of the accent.
  static Color _bottomOf(Color accent, double alpha) =>
      Color.lerp(AppColors.glassLower, accent, 0.16)!.withValues(alpha: alpha);

  static List<GlassShadow> _insets(Color rim) => [
        const GlassShadow(0, -2, 4, Color(0xB3000000)),
        GlassShadow(0, 1, 2, rim.withValues(alpha: 0.22)),
      ];

  // Compared by value, so a rebuild with the same colours does not repaint.
  @override
  bool operator ==(Object other) =>
      other is GlassLook &&
      listEquals(other.fill, fill) &&
      listEquals(other.stops, stops) &&
      other.rim == rim &&
      listEquals(other.shadows, shadows) &&
      listEquals(other.insetShadows, insetShadows) &&
      other.bevel == bevel &&
      other.shine == shine &&
      other.edgeLight == edgeLight;

  @override
  int get hashCode => Object.hash(
        Object.hashAll(fill),
        Object.hashAll(stops),
        rim,
        Object.hashAll(shadows),
        Object.hashAll(insetShadows),
        bevel,
        shine,
        edgeLight,
      );

  /// A button that is on: lit glass, glowing in [accent].
  factory GlassLook.lit(Color accent) {
    final rim = rimOf(accent);
    return GlassLook(
      fill: [
        AppColors.glassTop,
        AppColors.glassUpper,
        AppColors.glassLower,
        _bottomOf(accent, 1),
      ],
      stops: const [0, 0.30, 0.72, 1],
      rim: rim,
      shadows: [
        GlassShadow(0, 3, 10, accent.withValues(alpha: 0.18)),
        GlassShadow(0, 4, 6, AppColors.glassShadow.withValues(alpha: 0.55)),
      ],
      insetShadows: _insets(rim),
      bevel: AppColors.glassBevel.withValues(alpha: 0.3),
      shine: AppColors.glassShine.withValues(alpha: 0.6),
      edgeLight: accent,
    );
  }

  /// A button that is off: graphite glass, nothing glows.
  factory GlassLook.unlit() {
    final rim = AppColors.graphiteEdge.withValues(alpha: 0.9);
    return GlassLook(
      fill: const [
        AppColors.graphiteTop,
        AppColors.graphiteMid,
        AppColors.graphiteBottom,
      ],
      stops: const [0, 0.5, 1],
      rim: rim,
      shadows: [
        GlassShadow(0, 4, 6, AppColors.graphiteShadow.withValues(alpha: 0.55)),
      ],
      insetShadows: _insets(rim),
      // Figma dims the bevel to 50 % and the shine to 40 % here.
      bevel: AppColors.graphiteBevel.withValues(alpha: 0.15),
      shine: AppColors.graphiteShine.withValues(alpha: 0.24),
    );
  }

  /// The clock: the same glass, see-through (26 %), with a faint accent glow.
  factory GlassLook.clock(Color accent) {
    final rim = rimOf(accent);
    return GlassLook(
      fill: [
        AppColors.glassTop.withValues(alpha: 0.26),
        AppColors.glassUpper.withValues(alpha: 0.26),
        AppColors.glassLower.withValues(alpha: 0.26),
        _bottomOf(accent, 0.26),
      ],
      stops: const [0, 0.30, 0.72, 1],
      rim: rim,
      shadows: [
        GlassShadow(0, 3, 10, accent.withValues(alpha: 0.11)),
        GlassShadow(0, 4, 6, AppColors.glassShadow.withValues(alpha: 0.55)),
      ],
      insetShadows: _insets(rim),
    );
  }
}

/// A rounded piece of glass of [designSize] (Figma px) drawn at [scale], with
/// [child] on top.
class GlassSurface extends StatelessWidget {
  final GlassLook look;
  final Size designSize;
  final double scale;
  final Widget? child;

  const GlassSurface({
    super.key,
    required this.look,
    required this.designSize,
    this.scale = 1,
    this.child,
  });

  /// Corner radius of every glass piece, and the width of its rim.
  static const double radius = 13;
  static const double rimWidth = 1;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: designSize * scale,
      painter: _GlassPainter(look, scale),
      child: child == null ? null : SizedBox.fromSize(size: designSize * scale, child: child),
    );
  }
}

class _GlassPainter extends CustomPainter {
  final GlassLook look;
  final double s;

  const _GlassPainter(this.look, this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(box, Radius.circular(GlassSurface.radius * s));
    final inner = rrect.deflate(GlassSurface.rimWidth * s);

    // Shadows around the glass: never drawn behind it, so a see-through glass
    // does not darken.
    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(box.inflate(60 * s)),
      Path()..addRRect(rrect),
    );
    canvas.save();
    canvas.clipPath(outside);
    for (final sh in look.shadows) {
      canvas.drawRRect(
        rrect.shift(Offset(sh.dx * s, sh.dy * s)),
        Paint()
          ..color = sh.color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sh.blur * s / 2),
      );
    }
    canvas.restore();

    // The glass.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: look.fill,
          stops: look.stops,
        ).createShader(box),
    );

    // Shadows inside its edge.
    canvas.save();
    canvas.clipRRect(inner);
    for (final sh in look.insetShadows) {
      final ring = Path.combine(
        PathOperation.difference,
        Path()..addRect(box.inflate(60 * s)),
        Path()..addRRect(inner.shift(Offset(sh.dx * s, sh.dy * s))),
      );
      canvas.drawPath(
        ring,
        Paint()
          ..color = sh.color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sh.blur * s / 2),
      );
    }
    canvas.restore();

    // The inner bevel, the shine along the top and the light along the bottom.
    if (look.bevel != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(3 * s, 3 * s, (size.width - 6 * s), (size.height - 6 * s)),
          Radius.circular(10 * s),
        ).deflate(0.325 * s),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.65 * s
          ..color = look.bevel!,
      );
    }
    if (look.shine != null) {
      final c = look.shine!;
      final line = Rect.fromLTWH(9 * s, 3 * s, 38 * s, 1 * s);
      canvas.drawRRect(
        RRect.fromRectAndRadius(line, Radius.circular(0.5 * s)),
        Paint()
          ..shader = LinearGradient(
            colors: [c.withValues(alpha: 0), c, c.withValues(alpha: 0)],
            stops: const [0, 0.65, 1],
          ).createShader(line),
      );
    }
    if (look.edgeLight != null) {
      final accent = look.edgeLight!;
      final centre = Color.lerp(accent, Colors.white, 0.4)!.withValues(alpha: 0.85);
      final line = Rect.fromLTWH(
          (size.width - 25 * s) / 2, size.height - 5 * s, 25 * s, 1.1 * s);
      final bar = RRect.fromRectAndRadius(line, Radius.circular(0.55 * s));
      canvas.drawRRect(
        bar.shift(Offset(0, 1 * s)),
        Paint()
          ..color = accent.withValues(alpha: 0.55)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2 * s),
      );
      canvas.drawRRect(
        bar,
        Paint()
          ..shader = LinearGradient(
            colors: [accent.withValues(alpha: 0), centre, accent.withValues(alpha: 0)],
          ).createShader(line),
      );
    }

    // The rim.
    canvas.drawRRect(
      rrect.deflate(GlassSurface.rimWidth * s / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = GlassSurface.rimWidth * s
        ..color = look.rim,
    );
  }

  @override
  bool shouldRepaint(_GlassPainter old) => old.look != look || old.s != s;
}
