import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Where one glyph goes along the curve: the point under its centre and how
/// far it is turned (radians, clockwise, 0 = upright).
class GlyphPlacement {
  final Offset position;
  final double rotation;

  const GlyphPlacement(this.position, this.rotation);
}

/// The geometry of text that follows the top arc of an ellipse. Pure math.
///
/// Distances are measured ALONG the curve from its very top, negative to the
/// left and positive to the right, so a centred text uses offsets that are
/// symmetric around 0.
abstract final class CurvedTextMath {
  static const double _step = 0.0005;

  /// The angle (radians from the top of the ellipse, >= 0) at which the arc
  /// length from the top reaches [length], for an ellipse with radii [a] and
  /// [b]. The point at angle `phi` is `(a·sin(phi), −b·cos(phi))` from the
  /// centre.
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

  /// The placement of a glyph [distance] along the curve from the top.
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
      // The tangent: it tilts up towards the top, so the left side leans
      // counter-clockwise (negative) and the right side clockwise.
      math.atan2(radiusY * math.sin(phi), radiusX * math.cos(phi)),
    );
  }

  /// How many of the animated dots are visible at [phase] (0..1) of their
  /// loop: 0, 1, 2 and 3 in turn.
  static int visibleDots(double phase, {int dotCount = 3}) =>
      (phase * (dotCount + 1)).floor().clamp(0, dotCount);
}

/// One glyph of a [CurvedTextLayout], ready to paint.
class CurvedGlyph {
  final TextPainter painter;
  final GlyphPlacement placement;

  /// Distance from the top of the glyph to its baseline.
  final double baseline;

  /// 0, 1, 2 for the animated dots (in order), -1 for every other glyph.
  final int dot;

  const CurvedGlyph(this.painter, this.placement, this.baseline, this.dot);
}

/// A caption laid out along the top of an ellipse: every glyph measured and
/// placed once, so painting it (even every frame) costs no text layout.
///
/// The text is `"$base ..."`: the base, a space, then three dots that are
/// always laid out (so the base never shifts when they appear) and only
/// painted when their turn has come.
class CurvedTextLayout {
  static const String dots = '...';

  final List<CurvedGlyph> glyphs;

  const CurvedTextLayout._(this.glyphs);

  /// Lays [base] out with [style] along the top of the ellipse centred on
  /// [center] with radii [radiusX] / [radiusY] (the baseline runs on it),
  /// centred on the top.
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

    // x of every character boundary (kerning included).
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

/// Paints a [CurvedTextLayout]. [phase] (0..1, looping) decides how many of
/// the three dots show; the painter repaints on every tick of it, without
/// rebuilding anything.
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
