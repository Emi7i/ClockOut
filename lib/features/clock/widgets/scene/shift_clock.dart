import '../../../../core/constants/constants.dart';

/// Where the UFO is along its orbit, always computed from the persisted
/// clock-in time (never animated or remembered), so it is right after a resume
/// or restart. 0 at the start, 1 once [shiftLength] has passed. [timeScale] > 1
/// is the debug fast-forward; [startOffset] keeps the UFO from jumping when the
/// intro hands over to the orbit (debug only).
double shiftOrbitFraction({
  required DateTime clockedInAt,
  required DateTime now,
  double timeScale = 1,
  Duration startOffset = Duration.zero,
  Duration shiftLength = AppConstants.shiftDuration,
}) {
  final elapsed = now.difference(clockedInAt) - startOffset;
  final scaled = elapsed.inMicroseconds * timeScale;
  return (scaled / shiftLength.inMicroseconds).clamp(0.0, 1.0);
}
