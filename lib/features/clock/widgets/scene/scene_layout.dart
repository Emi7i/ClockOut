import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Maps the Figma frame (388×764 design pixels) onto the real screen, scaled
/// by the screen WIDTH. Top-anchored elements keep their distance from the top,
/// bottom-anchored ones (Earth, caption) from the bottom, so taller phones get
/// more sky in between.
class SceneLayout {
  static const double designWidth = 388;
  static const double designHeight = 764;

  final Size size;
  final double scale;

  final double bottomShift;

  SceneLayout(this.size)
      : scale = size.width / designWidth,
        bottomShift = size.height - designHeight * (size.width / designWidth);

  const SceneLayout._(this.size, this.scale, this.bottomShift);

  /// The phone the running-shift screens and swipe hints were tuned on by eye
  /// (Samsung Galaxy A55). Their coordinates are design pixels AS THEY LOOK ON
  /// THIS PHONE.
  static const double referencePhoneWidth = 384;
  static const double referencePhoneHeight = 832;

  static const double referenceDesignHeight =
      referencePhoneHeight * designWidth / referencePhoneWidth;

  /// Pixels per design pixel, relative to the reference phone.
  double get heightRatio => size.height / referenceDesignHeight;

  /// Layout for a BLOCK of things that should look the same on every phone: its
  /// top edge sits at the same SHARE of the screen's height as on the reference
  /// phone and everything in it moves together. Place its things with
  /// `bottomAnchored: true`.
  SceneLayout followingHeight({required double designTop}) => SceneLayout._(
        size,
        scale,
        designTop * (heightRatio - scale),
      );

  /// A copy in which bottom-anchored things never rise above [floor] (screen
  /// pixels from the top).
  SceneLayout keepBelow(double floor, {required double designTop}) =>
      SceneLayout._(size, scale, math.max(bottomShift, floor - designTop * scale));

  double s(double v) => v * scale;

  Rect rect(double left, double top, double w, double h,
      {bool bottomAnchored = false}) {
    return Rect.fromLTWH(
      left * scale,
      top * scale + (bottomAnchored ? bottomShift : 0),
      w * scale,
      h * scale,
    );
  }

  Widget place(
    double left,
    double top,
    double w,
    double h, {
    bool bottomAnchored = false,
    required Widget child,
  }) {
    return Positioned.fromRect(
      rect: rect(left, top, w, h, bottomAnchored: bottomAnchored),
      child: child,
    );
  }
}
