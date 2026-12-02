import 'active_session.dart';

class ClockOutResult {
  final ActiveSession session;

  /// False inside the grace period: nothing was written to the logs.
  final bool saved;

  const ClockOutResult({required this.session, required this.saved});
}
