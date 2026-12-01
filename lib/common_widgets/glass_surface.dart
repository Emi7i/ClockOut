import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/constants.dart';

/// CSS blur radius, not a sigma.
class GlassShadow {
  final double dx;
  final double dy;
  final double blur;
  final Color color;

  const GlassShadow(this.dx, this.dy, this.blur, this.color);

  // Compared by value so a rebuild with the same colours does not repaint.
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

class GlassLook {
  final List<Color> fill;
  final List<double> stops;

  final Color rim;

  final List<GlassShadow> shadows;
  final List<GlassShadow> insetShadows;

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

  static Color rimOf(Color accent) =>
      Color.lerp(Colors.white, accent, 0.16)!.withValues(alpha: 0.9);

  static Color _bottomOf(Color accent, double alpha) =>
      Color.lerp(AppColors.glassLower, accent, 0.16)!.withValues(alpha: alpha);

  static List<GlassShadow> _insets(Color rim) => [
        const GlassShadow(0, -2, 4, Color(0xB3000000)),
        GlassShadow(0, 1, 2, rim.withValues(alpha: 0.22)),
      ];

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
      bevel: AppColors.graphiteBevel.withValues(alpha: 0.15),
      shine: AppColors.graphiteShine.withValues(alpha: 0.24),
    );
  }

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

    final outside = Path.combine(
      PathOperation.difference,
      Path()..addRect(box.inflate(60 * s)),
      Path()..addRRect(rrect),
    );
    canvas.save();
    canvas.clipPath(outside);
    // Never drawn behind the glass, so a see-through glass does not darken.
    for (final sh in look.shadows) {
      canvas.drawRRect(
        rrect.shift(Offset(sh.dx * s, sh.dy * s)),
        Paint()
          ..color = sh.color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sh.blur * s / 2),
      );
    }
    canvas.restore();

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
