import '../entities/clock_out_result.dart';
import '../repositories/active_session_repository.dart';

/// ─────────────────────────────────────────────────────────────
///  CLOCK OUT USE CASE
/// ─────────────────────────────────────────────────────────────
class ClockOutUseCase {
  final ActiveSessionRepository _repository;

  const ClockOutUseCase(this._repository);

  Future<ClockOutResult> call() => _repository.clockOut();
}
