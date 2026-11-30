import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/constants.dart';
import 'scene_layout.dart';
import 'scene_timeline.dart';

/// The two sets of Figma's "sliding arrows".
enum SlidingArrowsKind {
  /// Day (frame `94:2730`): arrows pointing up, "statistics", a 2 s loop.
  day,

  /// Night (frame `3:3`): the same arrows turned over (pointing down), "shift"; the bright one travels down.
  night,
}

/// One set's timing and place. The opacities are Figma's rounded to the
/// nearest 5 % (11 → 10, 26 → 25, 14 → 15, 64 → 65); the times are Figma's
/// exactly. Rows are the arrows from the TOP one down; the last value of a row
/// equals its first, so the loop is seamless.
class _Spec {
  /// When each keyframe is, as a share of the loop.
  final List<double> times;
  final List<List<double>> values;
  final Duration duration;

  /// Top-left of the first (top) arrow's art, and the label's middle, in
  /// design pixels (the 388×764 Figma frame), before [SlidingArrows.liftUp].
  final Offset arrowsAt;
  final String label;
  final Offset labelCenter;

  /// Turned half a turn: the arrows point down.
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

// Day: Figma holds each value for the first 0.1 % of the loop, then eases
// from keyframe to keyframe; the bright arrow slides top → bottom → middle.
// The three arrows' art is 33.5 × 13.2 (Figma's 32 × 11.7 boxes, 10 px apart,
// plus the 0.75 px stroke on every side).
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

// Night: Day's animation turned a half turn, with the arrows pointing down. The
// same wave and timing in the same 2 s loop, but each arrow plays the part of
// the arrow opposite it on Day, so the bright one travels DOWN: the top arrow
// first, then the middle one, then the bottom one (on Day it travels up:
// bottom, middle, top). (Figma's own Night wave pads the loop to 3.5 s with a
// rest; it is not used.)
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

/// Figma's ease between keyframes: `cubic-bezier(0.37, 0, 0.63, 1)`.
const _ease = Cubic(0.37, 0, 0.63, 1);

List<List<Keyframe>> _tracksOf(_Spec s) => [
      for (final row in s.values)
        [
          for (var i = 0; i < s.times.length; i++)
            // The first keyframe's 0.1 % hold needs no ease of its own.
            Keyframe(s.times[i], row[i], i == 0 ? Curves.linear : _ease),
        ],
    ];

final Map<SlidingArrowsKind, List<List<Keyframe>>> _tracks = {
  for (final k in SlidingArrowsKind.values) k: _tracksOf(_specOf(k)),
};

/// How many arrows there are.
const int slidingArrowCount = 3;

/// Opacity of arrow [index] (0 = the top one) of [kind] at [t], the share
/// (0..1) of its loop that has run. Pure.
double arrowOpacity(SlidingArrowsKind kind, int index, double t) =>
    sampleTrack(_tracks[kind]![index], t);

/// The "sliding arrows": three small chevrons stacked above the Earth whose
/// brightness slides up and down in a loop, with a word under them. It says
/// which way to swipe: UP for the statistics on the Day scene ("statistics"),
/// DOWN for the shifts on the Night scene ("shift"). The pictures are only
/// decoration (untouchable, hidden from screen readers); the arrows and the
/// word together are ONE button, a tap area around both ([onTap], when given),
/// so a tap does what swiping that way does.
///
/// The positions are Figma's, raised by [liftUp], anchored to the bottom like
/// the Earth and the caption, so the arrows keep their distance from the Earth
/// on every phone.
class SlidingArrows extends StatefulWidget {
  final SceneLayout layout;
  final SlidingArrowsKind kind;

  /// Called when the arrows or their word are tapped. Null: not tappable (the
  /// owner leaves it out while the hint is mostly faded out).
  final VoidCallback? onTap;

  const SlidingArrows({
    super.key,
    required this.layout,
    required this.kind,
    this.onTap,
  });

  static const String asset = 'assets/icons/sliding_arrow.svg';

  /// How far above Figma's position the arrows sit, in design pixels. Tune it
  /// here.
  static const double liftUp = 20;

  static const double _step = 10;
  static const double _width = 33.5;
  static const double _height = 13.2;

  /// The label under the arrows of [kind].
  static String labelOf(SlidingArrowsKind kind) => _specOf(kind).label;

  /// What a screen reader says for the tap area of [kind].
  static String buttonLabelOf(SlidingArrowsKind kind) =>
      kind == SlidingArrowsKind.day ? 'Show statistics' : 'Show shift';

  /// The tap area, in design pixels: the arrows and the word under them, a
  /// little wider than the pictures (centred on them) and about 60 px tall, so
  /// it is easy to hit but stays clear of what is above it (the End shift early
  /// button) and below it.
  static const double tapHalfWidth = 40;
  static const double _tapAbove = 2; // above the top arrow
  static const double _tapBelow = 14; // below the middle of the word

  @override
  State<SlidingArrows> createState() => _SlidingArrowsState();
}

class _SlidingArrowsState extends State<SlidingArrows>
    with SingleTickerProviderStateMixin {
  late final _Spec _spec = _specOf(widget.kind);

  /// 0..1, looping: how far along the loop.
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
              // The arrow itself never changes, only how see-through it is.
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
