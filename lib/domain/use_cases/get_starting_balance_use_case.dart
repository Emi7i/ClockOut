import '../repositories/bank_repository.dart';

/// Reads the balance the time bank started with.
class GetStartingBalanceUseCase {
  final BankRepository _repository;

  const GetStartingBalanceUseCase(this._repository);

  Future<Duration> call() => _repository.getStartingBalance();
}
