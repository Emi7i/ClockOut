import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import 'scene_layout.dart';
import 'scene_timeline.dart';

/// Figma's "sliding arrows": Day (94:2730) points up, Night (3:3) points down.
enum SlidingArrowsKind {
  day,

  night,
}

/// Rows are the arrows from the TOP down; the last value of a row equals its
/// first, so the loop is seamless.
class _Spec {
  final List<double> times;
  final List<List<double>> values;
  final Duration duration;

  final Offset arrowsAt;
  final String label;
  final Offset labelCenter;

  final bool pointsDown;

  const _Spec({
    required this.times,
    required this.values,
    required this.duration,
    required this.arrowsAt,
    required this.label,
    required this.labelCenter,
    required this.pointsDown,
  });
}

const _day = _Spec(
  times: [0.0, 0.001, 0.40993, 0.67249, 1.0],
  values: [
    [1.00, 1.00, 0.10, 0.30, 1.00], // top
    [0.50, 0.50, 0.25, 1.00, 0.50], // middle
    [0.15, 0.15, 1.00, 0.65, 0.15], // bottom
  ],
  duration: AppConstants.slidingArrowsLoop,
  arrowsAt: Offset(177.25, 471.25),
  label: 'statistics',
  labelCenter: Offset(194, 516),
  pointsDown: false,
);

// Night is Day turned a half turn: each arrow plays the part of its opposite,
// so the bright one travels DOWN.
const _night = _Spec(
  times: [0.0, 0.001, 0.40993, 0.67249, 1.0],
  values: [
    [0.15, 0.15, 1.00, 0.65, 0.15], // top    = Day's bottom
    [0.50, 0.50, 0.25, 1.00, 0.50], // middle = Day's middle
    [1.00, 1.00, 0.10, 0.30, 1.00], // bottom = Day's top
  ],
  duration: AppConstants.slidingArrowsLoop,
  arrowsAt: Offset(177.25, 471.25), // the Day position
  label: 'shift',
  labelCenter: Offset(194, 516),
  pointsDown: true,
);

_Spec _specOf(SlidingArrowsKind kind) =>
    kind == SlidingArrowsKind.day ? _day : _night;

/// Figma's ease between keyframes: cubic-bezier(0.37, 0, 0.63, 1).
const _ease = Cubic(0.37, 0, 0.63, 1);

List<List<Keyframe>> _tracksOf(_Spec s) => [
      for (final row in s.values)
        [
          for (var i = 0; i < s.times.length; i++)
            Keyframe(s.times[i], row[i], i == 0 ? Curves.linear : _ease),
        ],
    ];

final Map<SlidingArrowsKind, List<List<Keyframe>>> _tracks = {
  for (final k in SlidingArrowsKind.values) k: _tracksOf(_specOf(k)),
};

const int slidingArrowCount = 3;

double arrowOpacity(SlidingArrowsKind kind, int index, double t) =>
    sampleTrack(_tracks[kind]![index], t);

/// Three chevrons with a word under them. Arrows and word are ONE tap area
/// ([onTap]): a tap does what swiping that way does. Anchored to the bottom
/// like the Earth.
class SlidingArrows extends StatefulWidget {
  final SceneLayout layout;
  final SlidingArrowsKind kind;

  /// Null: not tappable (left out while the hint is mostly faded out).
  final VoidCallback? onTap;

  const SlidingArrows({
    super.key,
    required this.layout,
    required this.kind,
    this.onTap,
  });

  static const String asset = 'assets/icons/sliding_arrow.svg';

  static const double liftUp = 20;

  static const double _step = 10;
  static const double _width = 33.5;
  static const double _height = 13.2;

  static String labelOf(SlidingArrowsKind kind) => _specOf(kind).label;

  static String buttonLabelOf(SlidingArrowsKind kind) =>
      kind == SlidingArrowsKind.day ? 'Show statistics' : 'Show shift';

  /// Wider than the pictures so it is easy to hit, but clear of the End shift
  /// early button.
  static const double tapHalfWidth = 40;
  static const double _tapAbove = 2; // above the top arrow
  static const double _tapBelow = 14; // below the middle of the word

  @override
  State<SlidingArrows> createState() => _SlidingArrowsState();
}

class _SlidingArrowsState extends State<SlidingArrows>
    with SingleTickerProviderStateMixin {
  late final _Spec _spec = _specOf(widget.kind);

  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: _spec.duration,
  )..repeat();

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.layout;
    final kind = widget.kind;
    final lift = SlidingArrows.liftUp;
    final pictures = Stack(
      children: [
        for (var i = 0; i < slidingArrowCount; i++)
          l.place(
            _spec.arrowsAt.dx,
            _spec.arrowsAt.dy - lift + SlidingArrows._step * i,
            SlidingArrows._width,
            SlidingArrows._height,
            bottomAnchored: true,
            child: AnimatedBuilder(
              key: ValueKey(kind == SlidingArrowsKind.day
                  ? 'sliding-arrow-$i'
                  : 'sliding-arrow-night-$i'),
              animation: _loop,
              // The arrow never changes, only how see-through it is.
              child: Transform.rotate(
                angle: _spec.pointsDown ? math.pi : 0,
                child: SvgPicture.asset(SlidingArrows.asset, fit: BoxFit.fill),
              ),
              builder: (context, arrow) => Opacity(
                opacity: arrowOpacity(kind, i, _loop.value),
                child: arrow,
              ),
            ),
          ),
        l.place(
          _spec.labelCenter.dx - 111,
          _spec.labelCenter.dy - lift - 20,
          222,
          40,
          bottomAnchored: true,
          child: Center(
            child: Text(
              _spec.label,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyles.swipeHint.copyWith(fontSize: l.s(16)),
            ),
          ),
        ),
      ],
    );

    final tapTop = _spec.arrowsAt.dy - lift - SlidingArrows._tapAbove;
    final tapBottom = _spec.labelCenter.dy - lift + SlidingArrows._tapBelow;
    return Stack(
      children: [
        // Only decoration: no touches, nothing for a screen reader.
        Positioned.fill(
          child: IgnorePointer(child: ExcludeSemantics(child: pictures)),
        ),
        if (widget.onTap != null)
          l.place(
            _spec.labelCenter.dx - SlidingArrows.tapHalfWidth,
            tapTop,
            SlidingArrows.tapHalfWidth * 2,
            tapBottom - tapTop,
            bottomAnchored: true,
            child: Semantics(
              button: true,
              label: SlidingArrows.buttonLabelOf(kind),
              child: ExcludeSemantics(
                child: GestureDetector(
                  key: ValueKey(kind == SlidingArrowsKind.day
                      ? 'sliding-arrows-tap'
                      : 'sliding-arrows-tap-night'),
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onTap,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
