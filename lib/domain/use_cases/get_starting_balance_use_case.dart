import '../repositories/bank_repository.dart';

class GetStartingBalanceUseCase {
  final BankRepository _repository;

  const GetStartingBalanceUseCase(this._repository);

  Future<Duration> call() => _repository.getStartingBalance();
}
