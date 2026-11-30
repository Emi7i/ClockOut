import 'package:material_ui/material_ui.dart';

/// Turns the page after a short drag or any flick. Use with
/// `PageView(pageSnapping: false)`, or the default snapping wraps this physics
/// and takes over.
class SensitivePagePhysics extends ScrollPhysics {
  final int Function() startPage;

  final double switchFraction;

  const SensitivePagePhysics({
    required this.startPage,
    this.switchFraction = 0.15,
    super.parent,
  });

  @override
  SensitivePagePhysics applyTo(ScrollPhysics? ancestor) => SensitivePagePhysics(
        startPage: startPage,
        switchFraction: switchFraction,
        parent: buildParent(ancestor),
      );

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    // Let the parent handle overscroll at the edges.
    if ((velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent)) {
      return super.createBallisticSimulation(position, velocity);
    }

    final tolerance = toleranceFor(position);
    final start = startPage();
    final dragged = position.pixels / position.viewportDimension - start;

    final int target;
    if (velocity.abs() > tolerance.velocity) {
      target = start + (velocity > 0 ? 1 : -1);
    } else if (dragged.abs() > switchFraction) {
      target = start + (dragged > 0 ? 1 : -1);
    } else {
      target = start;
    }

    final targetPixels = target * position.viewportDimension;
    if ((targetPixels - position.pixels).abs() < tolerance.distance) {
      return null;
    }

    return ScrollSpringSimulation(
      spring,
      position.pixels,
      targetPixels,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}
