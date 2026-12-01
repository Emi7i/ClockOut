abstract interface class BankRepository {
  Future<Duration> getStartingBalance();

  Future<void> setStartingBalance(Duration balance);
}
