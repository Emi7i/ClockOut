import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'scene_timeline.dart';

/// Geometry of the UFO group in the 388×764 design frame (saucer and beam, one
/// box transformed about its centre like the Figma "ufo" frame). Pure math.
abstract final class UfoGeometry {
  static const Rect box = Rect.fromLTWH(130.6, 215.3, 125.05, 148.97);

  static const Rect saucer = Rect.fromLTWH(1.2, 0, 123.9, 41.7);

  static const Rect beam = Rect.fromLTWH(-5.33, 11.86, 136.7, 121.7);

  static const Offset earthCenter = Offset(194.5, 769);
  static const double earthRadiusX = 196.5;
  static const double earthRadiusY = 176;

  static const double ringClearance = 30;

  static const Offset ringCenter = earthCenter;
  static const double ringRadiusX = earthRadiusX + ringClearance;
  static const double ringRadiusY = earthRadiusY + ringClearance;

  static const double orbitLeftX = 34;

  static Offset get boxCenter => box.center;

  static Offset get saucerCenter => saucer.center;

  static Offset ringPoint(double a) =>
      ringCenter + Offset(math.cos(a) * ringRadiusX, math.sin(a) * ringRadiusY);

  /// Banks along the tangent (0 = level at the very top).
  static double ringTangent(double a) =>
      math.atan2(math.cos(a) * ringRadiusY, -math.sin(a) * ringRadiusX);

  static double get orbitStartAngle =>
      -math.acos(((orbitLeftX - ringCenter.dx) / ringRadiusX).clamp(-1.0, 1.0));

  static double get orbitEndAngle => -math.pi - orbitStartAngle;
}

/// Includes how much of the screen's extra height the translation absorbs: 0
/// above the card, 1 on the ring.
class UfoPose {
  final Offset translation;
  final double rotation;
  final double scale;
  final double bottomBlend;

  const UfoPose(this.translation, this.rotation, this.scale, this.bottomBlend);

  /// The Figma intro keyframes, untouched (they end on the original circle).
  factory UfoPose._figma(double t) => UfoPose(
        Offset(ShiftTimeline.translateX(t), ShiftTimeline.translateY(t)),
        ShiftTimeline.rotation(t),
        ShiftTimeline.scale(t),
        0,
      );

  /// Follows the Figma path but is steered over the last stretch to land
  /// exactly on the ring's left end.
  factory UfoPose.intro(double t) {
    final figma = UfoPose._figma(t);
    final w =
        (figma.translation.dy / ShiftTimeline.endTranslateY).clamp(0.0, 1.0);

    final end = UfoPose._figma(1);
    final landing = UfoPose.atSaucer(
      UfoGeometry.ringPoint(UfoGeometry.orbitStartAngle),
      UfoGeometry.ringTangent(UfoGeometry.orbitStartAngle),
      ShiftTimeline.endScale,
      1,
    );
    return UfoPose(
      figma.translation + (landing.translation - end.translation) * w,
      figma.rotation + (landing.rotation - end.rotation) * w,
      figma.scale,
      w,
    );
  }

  Offset get saucerCenter {
    final o = UfoGeometry.boxCenter;
    final p = UfoGeometry.saucerCenter - UfoGeometry.box.size.center(Offset.zero);
    final cos = math.cos(rotation), sin = math.sin(rotation);
    final r = Offset(
      (p.dx * cos - p.dy * sin) * scale,
      (p.dx * sin + p.dy * cos) * scale,
    );
    return o + translation + r;
  }

  factory UfoPose.atSaucer(
      Offset point, double rotation, double scale, double bottomBlend) {
    final zero = UfoPose(Offset.zero, rotation, scale, bottomBlend);
    return UfoPose(point - zero.saucerCenter, rotation, scale, bottomBlend);
  }
}

abstract final class UfoOrbit {
  static double angleAt(double f) {
    final c = f.clamp(0.0, 1.0);
    return UfoGeometry.orbitStartAngle +
        (UfoGeometry.orbitEndAngle - UfoGeometry.orbitStartAngle) * c;
  }

  static Offset saucerAt(double f) => UfoGeometry.ringPoint(angleAt(f));

  static UfoPose poseAt(double f) => _poseAtAngle(angleAt(f));

  static UfoPose _poseAtAngle(double a) => UfoPose.atSaucer(
        UfoGeometry.ringPoint(a),
        UfoGeometry.ringTangent(a),
        ShiftTimeline.endScale,
        1,
      );

  // The UFO keeps going clockwise around the back of the Earth and re-enters
  // over the left edge; most of the lap is off-screen.

  static double get _loopEndAngle => UfoGeometry.orbitStartAngle + 2 * math.pi;

  static double loopSweep(double fromAngle) => _loopEndAngle - fromAngle;

  /// The longest loop: from the right end, where a full 8 h shift ends.
  static double get fullLoopSweep => loopSweep(UfoGeometry.orbitEndAngle);

  static UfoPose loopPose(double fromAngle, double u) =>
      _poseAtAngle(fromAngle + loopSweep(fromAngle) * u.clamp(0.0, 1.0));
}
