import '../repositories/bank_repository.dart';
import '../repositories/log_repository.dart';
import '../stats/ledger_stats.dart';

class AdjustBankUseCase {
  final LogRepository _logs;
  final BankRepository _bank;

  const AdjustBankUseCase(this._logs, this._bank);

  /// Returns how much the bank changed.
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
