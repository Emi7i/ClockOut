import '../../../../core/constants/constants.dart';

/// Where the UFO is along its orbit, always computed from the persisted
/// clock-in time (never animated or remembered), so it is right after a resume
/// or restart. 0 at the start, 1 once [shiftLength] has passed.
double shiftOrbitFraction({
  required DateTime clockedInAt,
  required DateTime now,
  Duration shiftLength = AppConstants.shiftDuration,
}) {
  final elapsed = now.difference(clockedInAt);
  return (elapsed.inMicroseconds / shiftLength.inMicroseconds).clamp(0.0, 1.0);
}
