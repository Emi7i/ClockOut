import '../repositories/bank_repository.dart';
import '../repositories/log_repository.dart';
import '../stats/ledger_stats.dart';

/// ─────────────────────────────────────────────────────────────
///  ADJUST BANK USE CASE
///  Sets the time bank to the balance the user wants, by adding or
///  subtracting the difference from the STARTING BALANCE. The logs are never
///  touched, so the days stay exactly as they were.
///
///  bank = starting balance + sum of every log's bonus, so the new starting
///  balance is `wanted - sum of the bonuses`, and the change is
///  `wanted - the current bank`.
/// ─────────────────────────────────────────────────────────────
class AdjustBankUseCase {
  final LogRepository _logs;
  final BankRepository _bank;

  const AdjustBankUseCase(this._logs, this._bank);

  /// Makes the bank equal [wantedBalance]. Returns how much the bank changed
  /// (positive = added, negative = taken off, zero = already right).
  Future<Duration> call(Duration wantedBalance) async {
    final logs = await _logs.getLogs();
    final start = await _bank.getStartingBalance();
    final change =
        wantedBalance - bankBalance(logs, startingBalance: start);
    if (change == Duration.zero) return Duration.zero;

    await _bank.setStartingBalance(start + change);
    return change;
  }
}
