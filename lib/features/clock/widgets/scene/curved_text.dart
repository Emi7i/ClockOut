import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class GlyphPlacement {
  final Offset position;
  final double rotation;

  const GlyphPlacement(this.position, this.rotation);
}

/// Geometry of text that follows the top arc of an ellipse. Pure math.
/// Distances are measured ALONG the curve from its very top, negative to the
/// left.
abstract final class CurvedTextMath {
  static const double _step = 0.0005;

  static double phiForArc(double length, double a, double b) {
    var phi = 0.0;
    var travelled = 0.0;
    while (travelled < length && phi < math.pi / 2) {
      final mid = phi + _step / 2;
      final ds = math.sqrt(
            math.pow(a * math.cos(mid), 2) + math.pow(b * math.sin(mid), 2),
          ) *
          _step;
      if (travelled + ds >= length) {
        return phi + _step * (length - travelled) / ds;
      }
      travelled += ds;
      phi += _step;
    }
    return phi;
  }

  static GlyphPlacement placeAt(
    double distance, {
    required Offset center,
    required double radiusX,
    required double radiusY,
  }) {
    final sign = distance < 0 ? -1.0 : 1.0;
    final phi = sign * phiForArc(distance.abs(), radiusX, radiusY);
    return GlyphPlacement(
      Offset(
        center.dx + radiusX * math.sin(phi),
        center.dy - radiusY * math.cos(phi),
      ),
      // The tangent tilts up towards the top: the left side leans
      // counter-clockwise, the right clockwise.
      math.atan2(radiusY * math.sin(phi), radiusX * math.cos(phi)),
    );
  }

  static int visibleDots(double phase, {int dotCount = 3}) =>
      (phase * (dotCount + 1)).floor().clamp(0, dotCount);
}

class CurvedGlyph {
  final TextPainter painter;
  final GlyphPlacement placement;

  final double baseline;

  final int dot;

  const CurvedGlyph(this.painter, this.placement, this.baseline, this.dot);
}

/// Every glyph is measured and placed once, so painting it (even every frame)
/// costs no layout. The dots are always laid out, so the base never shifts when
/// they appear.
class CurvedTextLayout {
  static const String dots = '...';

  final List<CurvedGlyph> glyphs;

  const CurvedTextLayout._(this.glyphs);

  factory CurvedTextLayout.build({
    required String base,
    required TextStyle style,
    required Offset center,
    required double radiusX,
    required double radiusY,
  }) {
    final text = '$base $dots';
    final whole = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    final edges = [
      for (var i = 0; i <= text.length; i++)
        whole.getOffsetForCaret(TextPosition(offset: i), Rect.zero).dx,
    ];
    final total = edges.last;
    whole.dispose();

    final firstDot = text.length - dots.length;
    final glyphs = <CurvedGlyph>[];
    for (var i = 0; i < text.length; i++) {
      if (text[i] == ' ') continue;
      final painter = TextPainter(
        text: TextSpan(text: text[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      final centre = (edges[i] + edges[i + 1]) / 2 - total / 2;
      glyphs.add(CurvedGlyph(
        painter,
        CurvedTextMath.placeAt(
          centre,
          center: center,
          radiusX: radiusX,
          radiusY: radiusY,
        ),
        painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        i >= firstDot ? i - firstDot : -1,
      ));
    }
    return CurvedTextLayout._(glyphs);
  }

  void dispose() {
    for (final g in glyphs) {
      g.painter.dispose();
    }
  }
}

/// The painter repaints on every tick of [phase] without rebuilding anything.
class CurvedTextPainter extends CustomPainter {
  final CurvedTextLayout layout;
  final Animation<double> phase;

  CurvedTextPainter({required this.layout, required this.phase})
      : super(repaint: phase);

  @override
  void paint(Canvas canvas, Size size) {
    final visible = CurvedTextMath.visibleDots(phase.value);
    for (final g in layout.glyphs) {
      if (g.dot >= visible) continue; // not its turn yet (-1 never skips)
      canvas.save();
      canvas.translate(g.placement.position.dx, g.placement.position.dy);
      canvas.rotate(g.placement.rotation);
      g.painter.paint(canvas, Offset(-g.painter.width / 2, -g.baseline));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CurvedTextPainter old) =>
      old.layout != layout || old.phase != phase;
}
