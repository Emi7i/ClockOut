/// ─────────────────────────────────────────────────────────────
///  BANK REPOSITORY  –  Abstract Contract
///  The time bank is the STARTING BALANCE plus the sum of every log's bonus.
///  The starting balance is the one number stored for it: 0 until the user
///  corrects the bank (see `AdjustBankUseCase`).
/// ─────────────────────────────────────────────────────────────
abstract interface class BankRepository {
  /// The balance the bank started with (can be negative).
  Future<Duration> getStartingBalance();

  /// Replaces the starting balance.
  Future<void> setStartingBalance(Duration balance);
}
