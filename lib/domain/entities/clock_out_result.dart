import 'active_session.dart';

/// What happened when a shift was ended.
class ClockOutResult {
  /// The session that was ended.
  final ActiveSession session;

  /// False when the shift was shorter than the grace period
  /// (`AppConstants.clockOutGracePeriod`) and was thrown away instead of
  /// being written to the logs.
  final bool saved;

  const ClockOutResult({required this.session, required this.saved});
}
