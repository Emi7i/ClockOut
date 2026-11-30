import 'package:material_ui/material_ui.dart';

/// One orbit of the Night scene: a single cubic Bézier in design pixels of the
/// 388×764 frame, fitted to the Figma "Paths" frame (6:581). ONE path that a
/// body rides; the solid / dashed split is decided by the body's progress.
class OrbitCurve {
  final Offset start;
  final Offset control1;
  final Offset control2;
  final Offset end;

  const OrbitCurve(this.start, this.control1, this.control2, this.end);

  Path toPath(double scale) {
    Offset s(Offset o) => o * scale;
    return Path()
      ..moveTo(s(start).dx, s(start).dy)
      ..cubicTo(s(control1).dx, s(control1).dy, s(control2).dx, s(control2).dy,
          s(end).dx, s(end).dy);
  }
}

/// The stat's range is squeezed in between [OrbitCurves.trackPadding] at each
/// end; the orbit itself is still drawn from edge to edge.
double trackFraction(
  double progress, {
  double padding = OrbitCurves.trackPadding,
}) =>
    padding + progress.clamp(0.0, 1.0) * (1 - 2 * padding);

abstract final class OrbitCurves {
  static const top = OrbitCurve(
    Offset(0, 220.5),
    Offset(119.216, 117.373),
    Offset(275.76, 125.981),
    Offset(390.5, 214.0),
  );

  static const middle = OrbitCurve(
    Offset(-3, 347.875),
    Offset(119.804, 243.794),
    Offset(273.733, 254.503),
    Offset(387.5, 341.375),
  );

  static const bottom = OrbitCurve(
    Offset(0, 472.875),
    Offset(117.3, 372.664),
    Offset(272.637, 375.924),
    Offset(390.5, 466.375),
  );

  static const double strokeWidth = 3;
  static const double dashLength = 3;
  static const double gapLength = 4;

  /// Keeps the bodies off the screen edge: 0.125 is where the moon sits at 1 h
  /// of its 8 h track.
  static const double trackPadding = 0.125;

  /// Only a visual reference: the real positions come from the stats.
  static const double topFigma = 0.528;
  static const double middleFigma = 0.688;
  static const double bottomFigma = 0.309;
}
