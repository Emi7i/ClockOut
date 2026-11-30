import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Maps the Figma frame (388×764 design pixels) onto the real screen.
///
/// Everything scales uniformly with the screen WIDTH. Elements anchored to
/// the top keep their distance from the top; elements anchored to the bottom
/// (Earth, atmosphere, horizon, aurora, caption) keep their distance from the
/// bottom, so taller phones (390×844) simply get more sky in between.
class SceneLayout {
  static const double designWidth = 388;
  static const double designHeight = 764;

  final Size size;
  final double scale;

  /// Extra vertical offset applied to bottom-anchored elements.
  final double bottomShift;

  SceneLayout(this.size)
      : scale = size.width / designWidth,
        bottomShift = size.height - designHeight * (size.width / designWidth);

  const SceneLayout._(this.size, this.scale, this.bottomShift);

  /// The phone the running-shift screens and the swipe hints were tuned on, by
  /// eye: a Samsung Galaxy A55, 384 × 832 dp (1080 × 2340 px at 450 dpi). The
  /// coordinates of those things are design pixels (the 388-wide frame) AS THEY
  /// LOOK ON THIS PHONE, which is taller than the 764 px Figma frame.
  static const double referencePhoneWidth = 384;
  static const double referencePhoneHeight = 832;

  /// The reference phone's height in design pixels (it is 76.7 more than the
  /// Figma frame's 764).
  static const double referenceDesignHeight =
      referencePhoneHeight * designWidth / referencePhoneWidth;

  /// How much a vertical position stretches on this screen compared with the
  /// reference phone: this screen's height over the reference's, in pixels per
  /// design pixel. 1 / [scale] on a phone with the reference's proportions.
  double get heightRatio => size.height / referenceDesignHeight;

  /// This layout for a BLOCK of things (a screen's buttons and texts) that
  /// should look the same on every phone: the block's top edge, at design y
  /// [designTop], sits at the same SHARE of the screen's height as on the
  /// reference phone, and the block keeps its shape: everything in it moves by
  /// the same amount, so the gaps between its things are only ever scaled by
  /// the width, like the things themselves.
  ///
  /// Place the block's things with `bottomAnchored: true`: that applies this
  /// layout's [bottomShift], which is now the block's shift. On the reference
  /// phone it is exactly 0, so things are where they were tuned.
  SceneLayout followingHeight({required double designTop}) => SceneLayout._(
        size,
        scale,
        designTop * (heightRatio - scale),
      );

  /// A copy in which bottom-anchored things never rise above [floor] (screen
  /// pixels from the top edge): [bottomShift] is raised just enough that
  /// something drawn at design y [designTop] (bottom-anchored) is no higher
  /// than [floor]. On a phone with room nothing changes, so things still keep
  /// their distance from the bottom; on a short one they stop under the top
  /// bar instead of running into it.
  SceneLayout keepBelow(double floor, {required double designTop}) =>
      SceneLayout._(size, scale, math.max(bottomShift, floor - designTop * scale));

  /// Design pixels → screen pixels.
  double s(double v) => v * scale;

  /// Rect for a layer given in design coordinates.
  Rect rect(double left, double top, double w, double h,
      {bool bottomAnchored = false}) {
    return Rect.fromLTWH(
      left * scale,
      top * scale + (bottomAnchored ? bottomShift : 0),
      w * scale,
      h * scale,
    );
  }

  /// Positions [child] at a design-coordinate rect inside a [Stack].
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
